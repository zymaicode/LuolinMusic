# 20261115 WebView 承载第三方脚本的两个硬坑（Android）

> 环境：Android 13 / Redmi M2104K10AC / webview_flutter 4.14.1 / Flutter 3.50.0
> 结果：**已跑通**——WebView 中执行落雪源脚本 → lx.request 经 Dart 桥出网 → 拿到真实酷狗 hash

## 坑 1：JavaScriptChannel 在 JS 侧是 postMessage，不是 channel
- 错误写法：`LinBridge.channel(JSON.stringify(...))`
- 现象：Dart 侧完全收不到消息 → `ensureReady()` 20s 超时
- 真相：`addJavaScriptChannel('LinBridge', ...)` 在 JS 侧暴露的对象只有一个方法
  **`LinBridge.postMessage(string)`**（webview_flutter 4.x）。
- 正解：
  ```js
  LinBridge.postMessage(JSON.stringify({ kind: 'ready' }));
  ```

## 坑 2：runJavaScriptReturningResult 无法解析 Promise
- 错误假设：`window.__linDispatch(...)` 返回 Promise，Dart 侧 await 拿到结果。
- 现象：拿到的是字符串 `"Promise"`（Android WebView 不接受 JSON 化的 Promise），
  或用 `runJavaScript` 则完全没有返回值。
- 真相：**Android WebView 的 evaluateJavascript 只能同步取值**；异步结果必须回传。
- 正解：**callId + channel 回传**双通道
  ```dart
  // Dart → JS：单向触发，带 callId
  await controller.runJavaScript('__linDispatch(\$id, \$msg, "c1")');
  // JS → Dart：完成后 postMessage
  LinBridge.postMessage(JSON.stringify({ kind: 'result', callId: 'c1', payload: '...' }));
  // Dart 侧：按 callId 找 Completer 完成
  ```
- JS 侧还需要接收 Dart 的**异步桥回填**（如 http 请求结果）：
  ```js
  window.__linBridgeResolve = (reqId, payload) => { /* resolve pending promise */ };
  window.__linBridgeReject  = (reqId, err) => { /* reject */ };
  ```
  对应 Dart：`controller.runJavaScript('__linBridgeResolve("\$reqId", "\$json")')`

## 坑 3（衍生）：出网必须走 Dart 桥
- WebView 内 `fetch` 受 CORS 限制，跨域接口（酷狗搜索）直接被拦。
- 正解：脚本里所有 `lx.request` 都转发到 Dart，由 `HttpClient` 发请求，再把响应 JSON 回填。
- 好处：天然可审计、可限速、可加 UA/Referer（WebView 内做不到）。

## 已实现的能力（实测输出）
```
[LinRuntime] ready
loadScript => {ok: true, id: fixture}
init      => {ok: true, sources: {kg: {actions: [musicUrl], qualitys: [128k]}}}
dispatch  => {ok: true, result: {..., data: {type: 128k,
             url: "https://example.invalid/luolin-fixture/B3A52A7A958BF0AED0EBFBA2E9A818B7.mp3"}}}
```
（hash 为《晴天》128k 真实值，证明 lx.request → Dart → 酷狗搜索 → 回填 全链路成立）

## 未实现（明确记录）
- `lx.utils.crypto.md5 / aesEncrypt / rsaEncrypt`：当前抛 `UnimplementedError`。
  原因：Android 侧无 Node crypto；**不能给错误实现**（会导致签名静默失败）。
  方案：引 `crypto` 包，或复用宿主已有的 Rust 服务（`libkugou_server.so`）做。
- `lx.utils.zlib.deflate`：不需要（源脚本基本只用 inflate，已纯 JS 实现）。

## 防再犯
1. WebView 与 Dart 通信先确认"JS→Dart 用 postMessage，Dart→JS 用 runJavaScript"这两条单向通道。
2. 任何"等待 JS 异步结果"的设计，都必须走 callId + channel，不要指望返回值。
3. 新增桥能力前先想清楚"错误实现 vs 不实现"——**签名类工具宁可抛错，不可给假结果**。
