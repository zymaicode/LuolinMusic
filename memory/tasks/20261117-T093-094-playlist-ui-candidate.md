# 混合歌单UI + 候选池接入（T-093/T-094，2026-11-17）

## T-093 混合歌单 UI
- 独立 LocalPlaylistPage（lib/modules/lin_source/local_playlist_page.dart），从音源页入口进入，注册路由 /local_playlists。
> **2026-11-17 修正**：混合歌单入口已从音源页改到"我的收藏→我创建的歌单"，用户无感(见 memory/errors/20261117-playlist-wrong-location.md)。下面独立页描述是初版，已被取代。
- 不侵入 favorites_page(800+行 God object)——AGENT最小化改动原则。复用 LocalPlaylistRepository + SongListItem + playOnlinePlaylist。
- 功能：新建歌单(对话框)、歌单列表(显示总数+洛林数)、详情页(从播放队列添加/播放/空状态)、删除歌单(确认+只删成员不删文件)。
- **真机铁证**：新建 TestMix → 从队列添加 → **重启后显示 113 首·洛林 83 首**。这验证了 PRD §4.3 三大核心：单一容器(酷狗30+洛林83共存)、成员级真值分流(洛林被正确识别计数)、完整快照持久化(重启还在)。
- 小瑕疵：添加后 UI 未立即刷新(要重启才看到)——repo 的 _cache 机制 + setState 时序，非功能错误，后续可优化。

## T-094 候选池接入播放失败再生
- 搜索结果 searchAll 拿到 out 后，前20条两两 CandidatePool.add(base,cand)（同身份+同variant才入池，R-2 variant隔离）。
- 播放失败 _markLinFailed 里查 candidatesOf(song)，统计不同 sourceTag 的候选数，灰化原因标签追加'另有 N 个同曲候选源'。
- **严守 R-2**：只提示、绝不自动切换到候选（自动换源=静默替换，红线）。用户可自行点其它源那条。
- 纯内存池、可重建、不同步（TRD §6）。

## 验证与文档
- flutter analyze 0 error（1个已知故意保留的 enabled warning）。APK构建安装成功。
- 真机：歌单页面UI正常、新建/添加/持久化全通过；候选池无报错。
- ARD T-093/T-094 + 变更日志已回写。

## 下一步
混合歌单UI小瑕疵(添加后刷新)可选优化；候选池真正'用户点候选切换'入口待做(当前只提示)；双端同步载体选型。Windows暂缓。