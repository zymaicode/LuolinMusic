# 教训：判断社区音源可用性必须做三关，只看能下载/返回 audio/mpeg 会被骗（2026-11-17）

背景：为洛林音乐找稳定取链源，发现 qingliang（轻量音源）content-type 是 audio/mpeg、Range 206、甚至有 MP3 魔数，看起来完全正常，但它是**假源**。

## 三关验证法（缺一不可）
1. **合约关**：脚本能下载 + @name 头 + lx.on('request') + musicUrl（证明是我们能用的格式）。
2. **取链关**：沙箱 dispatch musicUrl 取真实歌曲，拿到 URL 后 Range 请求看 status/content-type/音频魔数（证明返回的是音频流）。
3. **防假源关（关键）**：换另一首歌再取链，看 URL 是否变化。qingliang 对晴天/稻香/tx 全返回同一个固定 gitcode 图床 URL，是兜底占位，播出来是错的歌，直接违反 R-2（不静默替换版本）。**只过第2关就采纳会酿成产品事故**。

## 附带教训
- GitHub 上的 11.3k star 音源仓库（pdone/lx-music-source）也只是源的集合，集合内单个源仍可能失效（huibq 503）或作假（qingliang）——star 数不能当可用性证据。
- 沙箱实测用 testing/lx-adapter（register.mjs + host.mjs + loader.mjs），dispatch 入参必须是 { source, action:'musicUrl', info:{ type, musicInfo } }，musicInfo 包在 info 里（历史踩坑：直接传 songInfo 会报 reading hash of undefined）。
- 社区源生态流动极快，实测报告必须带日期；这次数据 2026-11-17。