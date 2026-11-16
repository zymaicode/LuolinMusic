# T-085 洛林条目播放取链（2026-11-16 完成）

## 一句话
洛林条目的播放从「喂给酷狗 /song/url」（跨源借用，语义错误）改为**全链路按 sourceTag 走洛林源**。真机验证通过。

## 改了什么（全部在 testing/android-host/md3Music，可逆）
1. **数据载体**：`Song` 增加 `linMusicInfo`（Map<String,dynamic>?，6 处：字段/构造/fromJson/toJson/copyWith 参数+构造）；`LuolinSearchService._toSong` 填完整 raw map（musicSdk 归一的 hash/songmid/albumAudioId/types/_types）。
   - 为何必须：取链脚本要逐音质 hash、tx 的 strMediaMid、mg 的 copyrightId，这些不在 Song 展示字段里；不存就取错版本（R-2/R-3）。
2. **统一 helper**（player_provider.dart）：`_isLinSong` / `_linPlatformOf`（取 sourceTag 第2段）/ `_linQualityOf`（AudioQuality→128k/320k/flac/flac24bit）/ `_resolveLinUrl`（silent 参数）/ `_linFailedLabels` + `_markLinFailed` / `_clearLinFailure`。顶层类 `_LinPlayResult`（Dart 不允许 class 内嵌 class）。
3. **分流（10 处）**：三条主入口 `playOnlinePlaylist`/`playOnlineSong`/`_resolveAndPlayCurrentSong` + 边缘路径 `_prefetchPlaylistSong`(带 hasSourceFor 门禁防刷屏)/`_prefetchCdnUrl`(洛林早退)/卡死恢复×2/`_resolveAutomixUrl`/`_applyQualityToCurrent`(音质切换)/删除当前歌重建/crossfade 预加载。每处：洛林走 `_resolveLinUrl`，酷狗原样；结果归一到 playUrl/playQuality。
4. **登录门**（3 处）：`if (!_isLinSong && !isLoggedInWhenReady) → onLoginRequired`，洛林跳过（PRD F-014）。
5. **失败处理**：linFail 优先 → 灰化+原因标签，return/不弹酷狗弹窗、不 next 跳歌、不走酷狗 MV 兜底（R-4/R-5/F-009）。

## 文档先行（已回写）
- TRD §37.2：补真实落点表（交接记录的 `_resolvePlaybackUrlImpl` 落点是错的，该函数对在线歌直接 return song.url）+ 登录门说明。
- PRD F-014：补"洛林条目跳过酷狗登录门"。
- ARD：T-085 拆 a/b/c，全部 ✅；变更日志 + Progress Log + §6.2 风险关闭 + §7 Next Steps 更新。

## 真机验证（红米 M2104K10AC / Android13 / WiFi）
修复前：点洛林条目 → LinPlay 102~134 条刷屏、next 连锁 51 次、酷狗 song/url 3 条。
修复后：`LinPlay: 2 | next连锁: 0 | 酷狗song/url: 0 | 登录门: 0 | 酷狗弹窗: 0`（单次取链失败+灰化）。
- 搜索仍正常：春泥→83 条 / 2219ms / 4 平台。
- flutter analyze：0 error / 0 warning（37 条既有 info）。
- APK 构建 70s 成功，adb install 成功。
- 取链失败原因是社区源全失效（T-081：huibq 503 等），属生态现状，非代码缺陷。

## 关联
- 核心教训见 memory/errors/20261116-t085-god-object-multisite.md
- 交接更新见 memory/tasks/20261116-android-session-handoff.md（下一会话读）
