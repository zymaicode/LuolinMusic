# 20261116 WebView 内运行 Node 代码（musicSdk）的完整踩坑记录

> 场景：把落雪 `musicSdk`（Node/Electron 生态，303KB）搬进 Android WebView 运行。
> 结论：**成功**。网络层与序列化已验证（QQ 18833B / 咪咕 14754B，均为 HTTP 200 + 正确 JSON）。

## 一、Node API 打桩清单（musicSdk 的实际依赖）

| 模块 | 用到的地方 | 打桩文件 |
|---|---|---|
| `zlib` | kw/util.js、tx/qrcDecode.js、utils/request.js | `musicsdk-shim/zlib.js` |
| `crypto` | utils.js、kw/util.js、wy/utils/crypto.js、tx/utils/crypto.js | `musicsdk-shim/crypto.js` + `aes.js` |
| `dns` | musicSdk/utils.js | `musicsdk-shim/dns.js` |
| `crypto-js` | bd/songList.js | alias 到 crypto.js |
| `@renderer/utils` / `@renderer/store` | 多处 | 复用 lx-adapter shims |
| `@common/utils/lyricUtils/kg` | kg/lyric.js | `lyric-utils-kg.js`（显式抛错） |
| `Buffer`（全局） | 全处 | `lin-buffer.js` |

## 二、7 个真实坑（每个都花了时间）

### 坑 1：`assets/lin/musicsdk-shim/` 未注册 pubspec
- 现象：`Uncaught TypeError: Cannot destructure property 'aesEcbEncrypt' of 'globalThis.__linBlockCiphers' as it is undefined`
- 根因：`pubspec.yaml` 只写了 `assets/lin/`，**子目录不会自动递归**，aes.js 根本没进 APK
- 教训：Flutter assets 必须逐目录列出；新增子目录务必同步 pubspec

### 坑 2：`Buffer` 安装时机
- 现象：`Uncaught ReferenceError: Buffer is not defined`（bundle 顶层就用）
- 根因：bundle 是外部 `<script>`，**先于内联脚本**执行；等 runtime.html 的内联初始化再装就太晚
- 修法：`lin-buffer.js` 自身加载时立即 `installBuffer({force: true})`
- 坑中坑：Node 里 `globalThis.Buffer` 已存在，用 `if (!globalThis.Buffer)` 守卫会导致 `__linBufFrom` **不注入**

### 坑 3：`AbortSignal.any` 版本要求
- 现象：`Uncaught (in promise) TypeError: AbortSignal.any is not a function`
- 根因：需要 Chrome 116+，真机 WebView 是 **104**
- 修法：在 lin-runtime.js 顶部加 `AbortSignal.any` / `AbortSignal.timeout` 垫片

### 坑 4：WebView CORS
- 现象：所有请求 `Failed to fetch`
- 根因：音乐站点不返回 CORS 头，WebView 内 `fetch` 一律被拦
- 修法：**在 bundle 加载前**用走 Dart 桥的 fetch 覆盖 `window.fetch`
- 注意：覆盖必须早于 bundle 执行，否则 bundle 已捕获原生 fetch

### 坑 5：两个 pending 表不匹配
- 现象：请求发出去了，Dart 也返回了，但 JS 的 `.then` 永不触发
- 根因：Dart 侧调 `__linBridgeResolve`，但 fetch polyfill 等在 `__linFetchResolve`（独立 IIFE 的闭包）
- 修法：`__linBridgeResolve` 里先转发给 `__linFetchResolve`

### 坑 6：`res.headers.entries is not a function`
- 现象：`musicSdk` 报该错
- 根因：`bundle:458` 用 `Object.fromEntries(res.headers.entries())`，我的假 Response 只实现了 `get/forEach`
- 修法：补 `entries/keys/values/[Symbol.iterator]`，且 `entries()` 要返回**可迭代**

### 坑 7：`arrayBuffer()` 永远为空
- 现象：能拿到 200，但 `JSON.parse` 失败（空字符串）
- 根因：`bundle:447` 用 `Buffer.from(await res.arrayBuffer())`；
  我的 Dart 侧**按 content-type 二选一**返回 `body`（文本）或 `bodyBase64`（二进制），
  文本响应下 `bodyBase64` 是 null → arrayBuffer 解出空数组
- 修法：Dart 侧**同时**返回两者；JS 侧 arrayBuffer 兜底用文本字节

## 三、可复用结论

1. **移植 Node 库到 WebView 的通用做法**：esbuild alias 替换 Node 模块 + 全局打桩，**不改上游源码**。
2. **凡是异步回填，必须确认两侧 pending 表的键一致**（这次踩了）。
3. **假 Response 对象要尽量完整**（headers 的 entries/keys/values、body 的 text/json/arrayBuffer/clone）。
4. **Flutter assets 子目录必须显式注册**。
5. **老 WebView 缺的 Web API 要在脚本最顶部打桩**（bundle 之前）。

## 四、USB 供网（手机无网时的救命方案）

```powershell
node toolchain/scripts/usb-net-proxy.mjs        # HTTP + CONNECT 代理，绑 127.0.0.1:18080
adb reverse tcp:18080 tcp:18080                 # 手机 127.0.0.1:18080 → 电脑
flutter build apk --dart-define=LUOLIN_PROXY=http://127.0.0.1:18080
```

前提校验：
```powershell
adb shell "curl -s -m 15 -x http://127.0.0.1:18080 'http://songsearch.kugou.com/...'"   # 返回 JSON 即成功
```
