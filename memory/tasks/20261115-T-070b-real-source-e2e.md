# 20261115 T-070b 社区源取链端到端打通

- 目标：证明"落雪搜索 → 社区源 → 可播放直链"全链路成立（v0.1.0 核心假设）。
- 做法：
  1. 发现并核实社区仓 pdone/lx-music-source（11,277 stars，活跃），README 提供每源的 raw 在线导入链接 + gh-proxy 镜像。
  2. 用自建 loader 拉取 → 头部校验 → vm 沙箱加载 → 读取声明能力。
  3. 用 vendored 落雪 kg 搜索得到真实歌曲（含 _types 逐音质 hash）。
  4. 按上游 toOldMusicInfo 转旧结构，按 useInitUserApi.ts:52 组 payload → 派发 musicUrl → 校验直链。
- 结果：huibq 成功（1894ms），直链 HTTP 206 / audio/mpeg / 158,253B。
- 二次自我纠错：`info` 应为 `{ type, musicInfo }`，非扁平 songInfo。修正后成功。
- 5 源可用率 1/5（changqing 源站 522 / lx block ip / juhe API 500 / sixyin failed），失败全在外部。
- 产物：smoke-real-source.mjs、verify-sources.mjs、test-reports/20261115-P1b-community-sources.md
- 未验证：320k/flac/flac24bit、kw/tx/wy/mg 平台、长期稳定性、内置授权口径。
