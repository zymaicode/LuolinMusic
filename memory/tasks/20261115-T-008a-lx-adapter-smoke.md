# 20261115 T-008a lx-adapter 骨架跑通

- 目标：证明「落雪内核零改动 + 我们的适配层」可运行（v0.0.1 的核心假设）。
- 做法：
  1. 把 open-source/lx-music-desktop 的 utils/musicSdk（88 文件）原样复制到 testing/lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk。
  2. 不复制上游的 request.js / index.ts / message.ts，而在**相同解析路径**写自研同名实现（契约对齐）。
  3. node_modules/@renderer/{utils,store} 存根处理裸导入。
  4. loader.mjs 用 Node resolve hook 补 .js 扩展名（Node 24 已移除 specifier-resolution）。
  5. smoke-kg-search.mjs 发起真实搜索。
- 结果：OK latencyMs=202（晴天）/ 404（海阔天空），error_code=0，hash 与 PowerShell 手工请求逐位一致。
- 踩坑：
  1. Node 24 不支持 --experimental-specifier-resolution=node → 必须 resolve hook。
  2. process.versions.app（Electron 专有）在 Node 下 undefined，shim 必须 fallback，否则 bHh 签名路径崩。
  3. 生成 .mjs 时顶部用 # 注释会 SyntaxError（此前的错，已改为 //）。
- 未验证：kw/tx/wy/mg/bd、getMusicUrl、getLyric、代理、取消、QuickJS。
