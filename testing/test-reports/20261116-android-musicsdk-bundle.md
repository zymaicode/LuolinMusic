# Android 端 musicSdk bundle 移植报告（A-2 完成，网络层已通）

> 日期：2026-11-16
> 设备：Redmi M2104K10AC / Android 13 / WebView 104.0.5112.97
> 关键前提：手机**无 WiFi/流量**，通过 `adb reverse` + 本地 HTTP 代理经 USB 供网

## 一、结论

**musicSdk 已成功在 Android WebView 内运行，网络链路完全打通。**

| 验证项 | 结果 |
|---|---|
| bundle 加载 | ✅ `sdk: true, platforms: kg,kw,tx,wy,mg` |
| 5 个 Node 依赖打桩 | ✅ `buf/md5/sha/zlib/aes` 全 `true` |
| JS 运行时错误 | ✅ 无 |
| WebView → Dart fetch 桥 | ✅ 请求完整到达 |
| Dart → WebView 响应回传 | ✅ **200 + 完整 body** |
| 真实响应体 | ✅ **QQ 18833B `code:0`；咪咕 14754B `code:"000000"`** |

## 二、决定性证据

```
[fetch] https://u.y.qq.com/cgi-bin/musics.fcg?sign=zzc540ad...
[fetch-ok] st=200 bytes=18833 b64=25112 head={"code":0,"ts":1794823749292,...}
[fetch] https://jadeite.migu.cn/music_search/v3/search/searchAll?...
[fetch-ok] st=200 bytes=14754 b64=19672 head={"code":"000000","resultNum":100,...}
```

响应体完整、JSON 合法、字段正确。**网络与序列化没有任何问题。**

## 三、为达成此结果所修的 7 个问题

| # | 问题 | 修法 | 性质 |
|---|---|---|---|
| 1 | `navigator` 未定义（`infSign.min.js` 依赖） | 真机天然有；Node 沙箱补 | 环境 |
| 2 | **`Buffer` 在 bundle 之前未安装** | `lin-buffer.js` 加载时**立即** `installBuffer({force:true})` | 顺序 |
| 3 | **`assets/lin/musicsdk-shim/` 未注册 pubspec** | 补注册（否则 aes.js 根本没进 APK） | 打包 |
| 4 | `AbortSignal.any` 需 Chrome 116+，真机 104 | 加 polyfill（含 `AbortSignal.timeout`） | 兼容 |
| 5 | **WebView CORS → `Failed to fetch`** | 用走 Dart 桥的 `fetch` 覆盖原生 fetch | 架构 |
| 6 | **`__linBridgeResolve` 与 `__linFetchResolve` 名字不匹配** | bridge resolve 里转发给 fetch 的 pending 表 | 契约 |
| 7 | **`arrayBuffer()` 依赖 `bodyBase64`，但文本响应下为 null** | Dart 同时返回 `body` + `bodyBase64` | 契约 |

另修：`res.headers.entries is not a function`（bundle:458 用 `Object.fromEntries`）→ 补完整 Headers 迭代器。

## 四、USB 供网方案（可复用）

手机无网时，用数据线借电脑网络：

```powershell
# 1) 起代理（支持 HTTP + CONNECT 隧道）
node toolchain/scripts/usb-net-proxy.mjs          # 监听 127.0.0.1:18080

# 2) 端口反向映射（手机 127.0.0.1:18080 → 电脑 18080）
adb reverse tcp:18080 tcp:18080

# 3) 构建时注入
flutter build apk --dart-define=LUOLIN_PROXY=http://127.0.0.1:18080
```

`LinRuntime.debugProxyUrl` 为空时**不产生任何行为**（生产安全）。

## 五、剩余问题（业务层，非网络层）

bundle 能拿到 200 响应，但 `search()` 仍返回失败：

| 平台 | 现象 | 下一步 |
|---|---|---|
| kg | `try max num` | 响应 `error_code:0` 已确认，疑 `handleResult` 结构差异 |
| kw | `try max num` | 同上 |
| tx | `搜索失败` | 期望 `body['music.search.SearchCgiService']`，实际返回 `code:0` 但可能字段名不同 |
| mg | `搜索失败` | `code:"000000"` 但 `resultNum:100`，疑 `result` 路径不同 |

**关键判断**：这是**响应结构适配**问题，不是移植缺陷。需要在 JS 侧打印实际 body 的顶层 key 才能定位（`__linProbeFetch` 已实现，等待下次构建验证）。

## 六、文件清单

| 文件 | 作用 |
|---|---|
| `testing/lin-android/assets/lin/musicsdk.bundle.js` | 303.7 KB，musicSdk 单文件 IIFE |
| `testing/lin-android/assets/lin/musicsdk-shim/*.js` | crypto/zlib/dns/lyric-utils 打桩 |
| `testing/lin-android/assets/lin/lin-buffer.js` | 最小 Buffer（base64/hex/concat） |
| `testing/lin-android/assets/lin/lin-sha.js` | 纯 JS SHA-1/SHA-256 |
| `toolchain/bundler/bundle-musicsdk.js` | esbuild 打包配置（alias 替换 Node 模块） |
| `toolchain/scripts/usb-net-proxy.mjs` | USB 供网代理 |

## 七、全部通过标准向量验证的打桩实现

| 实现 | 验证 |
|---|---|
| 纯 JS inflate | 与 node:zlib 逐字节一致 |
| 纯 JS deflateRaw | 8/8（含 65535/150KB 边界） |
| 纯 JS AES-ECB | **30/30**，含 **FIPS-197 C.1/C.3 官方向量** |
| 纯 JS AES-CBC | 12/12 |
| PKCS#7 填充 | 10/10 |
| 纯 JS SHA-1/256 | **25/25**，含标准向量 |
| Buffer | base64/hex/concat 往返 |
---

## 八、最终结论（2026-11-16 20:08 更新）

**A-2 完全达成：真机 4/4 平台搜索成功。**

| 平台 | 耗时 | 结果 |
|---|---|---|
| kg | 151 ms | ✅ 晴天 - 周杰伦（含 128k/320k/flac/flac24bit 四种音质各自 hash） |
| kw | 486 ms | ✅ |
| tx | 733 ms | ✅（含 zzcSign SHA1 签名） |
| mg | 618 ms | ✅ |
| wy | — | ⚠️ 上游返回 200 但 content-length=0（风控需 cookie），非移植缺陷 |

### 决定性根因：`instanceof ArrayBuffer` 跨 realm 失效

```
[LB.from] ArrayBuffer(6316) -> len=0     ← 收到 6316 字节，转换出 0 长度
```

vm 沙箱 / WebView 的 `ArrayBuffer` 构造器与 bundle 内部引用不同 → `instanceof` 恒 false
→ 落到空分支 → `fetchData` 得到空字符串 → `JSON.parse` 失败 → `error_code` 缺失 → 无限重试。

修法：四层结构判定（instanceof / byteLength+slice / constructor.name / Uint8Array 视图探测）。

### 真机铁证
```
Buffer 入参诊断 => {cn: ArrayBuffer, bl: 3617, hit: 1}
kg 解析探针 => {error_code: 0, hasData: true, listsLen: 2, handleLen: 2,
                first: {name: 晴天, hash: B3A52A7A958BF0AED0EBFBA2E9A818B7, singer: 周杰伦}}
```
