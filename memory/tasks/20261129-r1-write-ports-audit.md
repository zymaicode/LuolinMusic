# R-1 写云入口系统审计（2026-11-29）

审计KugouApiClient 17写接口+34调用点，除上午修的'添加到歌单'，本轮又发现2个漏洞并修：
1. 播放历史上传：PlayHistorySyncService.onSongStarted只用albumAudioId判断,洛林歌会uploadPlayHistory写云。
2. CSCC听歌上报：ListenReportService同理会reportListenEvent写云。
修复：player_provider._handleListenReportSongChange加isLinSong判断,洛林歌跳过两个云上报(本地ListenStatsRecord保留)。
其余接口审计安全：uploadCloudSong(本地文件)/评论/封面/歌单搬迁(源头已堵)/MCP(外部hash边界)。
addTrackToPlaylist无拦截但0调用(死代码)。
报告:testing/test-reports/20261129-r1-write-ports-audit.md。同步Rust载体,两项目0 error。

教训:R-1三个入口(收藏已防/歌单成员/播放历史+听歌上报),防一处远远不够,必须逐入口审计。