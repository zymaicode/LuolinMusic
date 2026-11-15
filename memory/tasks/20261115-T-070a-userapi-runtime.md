# 20261115 T-070a user_api 运行时跑通

- 目标：实现落雪自定义源脚本的运行时，让"取链"这条唯一通道可用。
- 做法（严格按上游契约实现，不臆造）：
  1. `runtime/lx-runtime.mjs`：构造 `lx` 对象 —— request(callback 风格 + 取消)、send('inited'|'updateAlert')、on('request')、utils.crypto{aesEncrypt,aesDecrypt,rsaEncrypt,randomBytes,md5}、utils.buffer{from,bufToString}、utils.zlib{inflate,inflateRaw,deflate,deflateRaw}、currentScriptInfo、version='2.0.0'、env='desktop'；并对 musicUrl/lyric/pic 做上游同款校验。
  2. `runtime/host.mjs`：node:vm 沙箱，只注入白名单全局（不注入 require/process/fs/fetch），执行超时 5s。
  3. `runtime/loader.mjs`：在线拉取（redirect 手动、最多 3 跳）、9MB 上限、按上游解析 `/* */` 头部 @name/@version 等、deflate 落库、缓存读写。
  4. `fixtures/fixture-source.js`：夹具源，声明 kg/musicUrl，内部用 lx.request 真实访问酷狗搜索，返回占位 URL。
- 结果（真实输出）：validate OK / inited 形状正确 / dispatch 302ms 返回 URL / 负向用例 3 个全部通过。
- 自我纠错：此前文档中的 `apiVersion` 约定是我臆造；上游实际是 `/* */` 头部注释 + `@version` + `lx.version`。已改实现与 TRD §22.4。
- 未验证：真实社区源脚本、真实可播放直链、QuickJS 复用。
