# Android 端运行时验证报告（A2/A3 达成）

> 日期：2026-11-15
> 设备：Redmi M2104K10AC / Android 13 / arm64-v8a
> 构建：Flutter 3.50.0 + Gradle 9.5.0 + AGP 9.3.1 + NDK 28.2.13676358（lite flavor）
> APK：app-lite-debug.apk（182 MB，真机安装成功）

## 一、结论

**Android 端「WebView 承载第三方落雪源脚本 + 出网取链」全链路跑通。**

| 能力 | 状态 | 实测证据 |
|---|---|---|
| WebView 加载 assets + 注入 lx.* | ✅ | `[runtime] page loaded, runtime=object` + `ready` |
| 脚本 inited 能力声明 | ✅ | fixture: `{kg:{actions:[musicUrl],qualitys:[128k]}}` |
| 真实社区源加载 | ✅ | huibq: `{kw,kg,tx,wy,mg}` 各 `[128k,320k]` |
| 源脚本业务逻辑执行 | ✅ | `[script] Handle Action(musicUrl)` → 正确解析 musicInfo |
| `lx.request` 出网 | ✅ | 酷狗搜索 **HTTP 200 / 3619 bytes** |
| 同步 md5 | ✅ | `typeof === 'string'`，值 `0759cd7e869c69c9e5069234bad69b05` |
| Rust crypto 桥 | ✅ | md5 与 .NET 逐字符一致；aes/rsa 端点可达 |
| 真实取链（端到端） | ⚠️ | 链路通，但 huibq 上游 **503**（服务休眠/下线） |

## 二、关键实测日志

### 2.1 运行时初始化 + fixture 源
```
[LinSelfCheck] 宿主 Rust 服务: http://127.0.0.1:38015
[LinSelfCheck] 步骤 1/4：初始化运行时…
[LinScript] [runtime] page loaded, runtime=object
[LinRuntime] ready
[LinSelfCheck] loadScript => {ok: true, id: fixture}
[LinSelfCheck] init => {ok: true, sources: {kg: {actions: [musicUrl], qualitys: [128k]}}}
[LinSelfCheck] dispatch => {ok: true, result: {source: kg, action: musicUrl,
    data: {type: 128k, url: ".../B3A52A7A958BF0AED0EBFBA2E9A818B7.mp3"}}}
```
（hash 来自真实酷狗搜索，与桌面端/sidecar 一致）

### 2.2 crypto 同步语义
```
[LinSelfCheck] 步骤 5/5：crypto 语义验证（md5 必须同步）…
[LinSelfCheck] crypto => {ok: true, result: {...,
    url: "https://example.invalid/ok/0759cd7e869c69c9e5069234bad69b05.mp3"}}
```
脚本内断言 `typeof m === 'string'` 通过。

### 2.3 真实社区源（huibq）
```
[LinSelfCheck] 步骤 6/6：真实社区源（huibq）取链…
[LinSelfCheck] loadScript(huibq) => {ok: true, id: huibq}
[LinSelfCheck] init(huibq) => {ok: true, sources: {kw: {...128k,320k}, kg: {...}, tx: {...}, wy: {...}, mg: {...}}}
[LinScript] [script] Handle Action(musicUrl)
[LinScript] [script] source kg
[LinScript] [script] quality 128k
[LinScript] [script] musicInfo {"name":"晴天","singer":"周杰伦","hash":"B3A52A7A...",...}
[LinSelfCheck] 真实取链 => {ok: false, error: unknow error}
```

### 2.4 决定性探针（证明是上游问题）
自定义脚本内并发两个请求：
```
探针 => {ok: false, error: "huibq:503 bytes=256 | kugou-search:200 bytes=3619"}
```
| 目标 | 状态 | 判定 |
|---|---|---|
| `lxmusicapi.onrender.com` | **503 / 256 B** | 上游服务不可用（根路径也 503） |
| `songsearch.kugou.com` | **200 / 3619 B** | **我们的桥完全正常** |

## 三、架构定型

```
Flutter (Dart)
 ├─ LinRuntime（隐藏 WebView + 双向桥）
 │   ├─ assets/lin/lin-md5.js      纯 JS 同步 md5（17/17 验证）
 │   ├─ assets/lin/lin-runtime.js  纯 JS 版 lx.*（契约 11/11 验证）
 │   ├─ assets/lin/runtime.html    承载页（callId 双通道）
 │   └─ HttpClient 出网（绕开 WebView CORS，可审计/限速/加 UA）
 ├─ Rust 服务 /lin/crypto（md5/sha1/base64/aes/rsa，复用宿主 crypto.rs）
 └─ 自检页 /lin_selfcheck（7 步验证）
```

## 四、踩的坑（全部已修复并归档）

| # | 坑 | 真相 | 归档 |
|---|---|---|---|
| 1 | 构建环境 8 坑 | 路径空格/Gradle/AGP/NDK/镜像/flavor | memory/errors/20261115-android-build-environment.md |
| 2 | `LinBridge.channel()` 不存在 | JS 侧只有 `postMessage()` | memory/errors/20261115-webview-bridge-pitfalls.md |
| 3 | `runJavaScriptReturningResult` 拿不到 Promise | 只能同步取值 → callId + channel 回传 | 同上 |
| 4 | 源脚本用 `globalThis.lx` | 必须挂到 `window.lx` / `globalThis.lx` | 同上 |
| 5 | JSON body 不平铺 | `server.rs:999` 放在 `query["body"]` 下 | memory/errors/20261115-crypto-bridge-decision.md |
| 6 | NDK clang 在 Windows 是 .cmd | 直接调 .exe 报 os error 193；还需 llvm-ar | 同上 |
| 7 | md5 必须同步 | 纯 JS 实现（异步会静默产生错误签名） | 同上 |

## 五、下一个源验证的前提

当前可用的社区源需要重新筛选（huibq 已 503）。验证时只需替换
`assets/lin/sources/<name>.js`，自检页的「步骤 6」会自动跑通全流程。

判据：
- `init` 返回 sources 非空 → 脚本兼容
- 探针返回目标 API 状态码 → 网络与桥正常
- `dispatch` 返回 http(s) URL → 端到端成功

## 六、待办
- A4：接入 `player_provider`（15 处 `getSongUrlWithFallback` 包装）
- A5：Dart 侧健康度与熔断
- 筛选可用社区源并做多源取链
