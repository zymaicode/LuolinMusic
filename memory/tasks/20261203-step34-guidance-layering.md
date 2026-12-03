# 步3 导入引导 UI + 步4 分层核查（2026-12-03）

## 步3：导入引导 UI
问题：源大面积失效时，页面只有一片红色健康度，用户没有自救出口。
实现：`_buildGuidanceCard()` 在「探测为空」或「可用组合 < 半数」时置顶显示，给三个出口——导入文件 / 从链接导入 / 重新探测。
关键设计：判定抽成 `LinSourceGuidance.needed()/reason()` **纯函数**，6 条单测锁定边界（0/10 提示、2/10 提示、5/10 不提示、6/10 不提示、无源不叠加、文案与判定同源）。

## 步4：T-050 分层 + T-051 兼容面核查
**核查结论（不是新写代码）**：
- 搜索只走 musicSdk bundle（`runtime.html:419` `__linSearch` → `window.__linMusicSdk.search`），**从不遍历 `_caps`**；
- 取链只取声明 `musicUrl` 的源（`luolin_source_service.dart:256`）；
- 因此「导入源仅取链、不搜索」**由架构保证**，无需额外开关。
- T-051 的 user_api 面已完整：`lin-runtime.js:305-368` 提供 request/send/on/EVENT_NAMES/utils.crypto{aes,aesDecrypt,rsa,randomBytes,md5}/utils.buffer/zlib/version/env；Dart 桥 `lin_runtime.dart:151-158` 齐全（走宿主 Rust `/lin/crypto`）。未实现：zlib.deflate/deflateRaw。

## 本轮抓到的真回归（重要）
给脚本网络加「禁内网/回环」护栏后，**`/lin/crypto` 会被拦死**——因为 md5/aes/rsa 桥接是 `_bridgeHttp` 打宿主自己的 Rust 服务（`http://127.0.0.1:PORT`）。
若不修，kg 签名失败 → 取链全线崩，且表现为「源突然都不可用」，极难定位。
修法：把网络裁决抽成 `LinSourceValidator.networkBlockReason(url, hostApiBaseUrl:)` —— 同 host+**同端口**的宿主服务放行，其余内网一律拦。
用 4 条单测锁死（同 host+port 放行 / 端口不同拦截 / 宿主基址为空时拦截 / 白名单不放大到其它内网段）。

## 教训
- 给「脚本出站网络」加限制前，先枚举**应用自身**是否也走同一条通道（本项目的加密桥就是）。
- 安全护栏必须能单测，否则只能靠真机碰运气，一旦误伤表现为业务故障而非「被拦截」。

## 验证
两项目 analyze 0 error；新增 5 组单测全过（guidance 6 + layering 6 + network 4 + validator 16 + registry 7 = 39 条）；门禁 4 门全绿；同步 Rust 载体。