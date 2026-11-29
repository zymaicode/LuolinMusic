# R-1 洛林歌写云入口系统审计（2026-11-29）

## 审计范围：KugouApiClient 全部 17 个写接口 + 34 处调用点

### 已防护（此前就有）
- 收藏 toggleFavorite：sourceTag 非空走本地 sys:favorite，不写云（T-052）✅
- 添加到歌单 showAddToPlaylistDialog / addSongToPlaylist：本轮上午已加双拦截 ✅

### 本轮发现并修复（第二个/第三个漏洞）
1. **云端播放历史** PlayHistorySyncService.onSongStarted：只用 albumAudioId 判断云端身份，洛林歌(kg源含albumAudioId)会开段并 uploadPlayHistory 写云。修复：player_provider._handleListenReportSongChange 里 `isLinSong` 判断，洛林歌跳过 PlayHistorySync.onSongStarted（本地 ListenStatsRecord 仍保留，不写云）。
2. **酷狗CSCC听歌上报** ListenReportService.onSongStarted：同样条件 (isOnline && albumAudioId) 会 reportListenEvent 写云。修复：同上 `isLinSong` 判断，洛林歌 return 不上报。

### 审计为安全（无需改）
- addTrackToPlaylist(listid, Song)：无sourceTag拦截，但全项目0调用（死代码），且源头已堵。
- uploadCloudSong：用户主动上传本地文件，洛林歌是纯在线无本地文件，不涉及。
- deleteComment/publishComment：操作评论实体，不涉及歌曲成员。
- setPlaylistCover/uploadPlaylistCover：改歌单封面，不涉及歌曲。
- playlist_page.addPlaylistTracks：搬迁酷狗收藏歌单(云端已有成员)，源头已堵不会混入洛林歌。
- MCP写接口(mcp_tools_library_write)：外部协议传hash字符串，无法区分来源，属App外边界，非本轮范围。

## 修复位置
player_provider.dart:1486,1501 — `final isLinSong = song.sourceTag != null && song.sourceTag!.isNotEmpty;`

## 验证
analyze 0 error；同步Rust载体（常驻规则）。

## 教训
红线防护必须在每个写入口逐一审计。同一个 R-1 原则下发现了3个入口（收藏已防、歌单成员上午修、播放历史+听歌上报本轮修），说明'防一处'远远不够。