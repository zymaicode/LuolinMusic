# 安卓端打磨10项（2026-11-19）

## 全部完成
1. F-013来源标签全链路: 列表(SongListItem已有徽章)+MD3/AM播放页副标题加来源(洛林·XX),_titleSpec统一形变槽位一致。
2. F-017取链诊断: LinResolveTracer(环形50条,按songId)记录走哪条源/耗时/失败尝试;LinResolveResult加attemptLog;LinResolveTraceSheet详情弹窗;SongListItem更多菜单加'取链诊断'入口(洛林歌曲)。
3. F-018偏移自学习: LyricOffsetLearner(SharedPreferences按recordingId)从用户调偏移时learn,切歌updateForSong同步notifier,播放页MD3/AM叠加currentOffset。
4. F-003云歌单另存: 歌单页加'另存为洛林歌单'按钮→LocalPlaylistRepository.create+addSong。
5. F-008双源展示开关: SettingsRepository.showLinInSearch+搜索页filter按钮(默认开)+合并时过滤_linResults。
6. F-009下架引导: 无法播放弹窗加'去洛林找同曲'(SongPage initialQuery=歌名+歌手),仅酷狗歌曲显示。
7. F-016一键体检: 全源面板加汇总(可播X/失败Y/共Z)+一键体检按钮。
8. F-011健康度统计: 治理面板健康度区加平均成功率/熔断数/待验证数。
9. F-014账号兜底: 洛林条目跳过酷狗登录门(代码已实现,文档确认)。
10. F-019智能预取: 播放列表预取3首+URL跨会话缓存(已实现,文档确认)。

## 附带
- PRD功能总表16项状态同步(之前大量已完成却标'待开发')。
- Tab测试期望补lin_sources(R37遗留测试债)。

## 验证
- 全量analyze 0 error、全量单测634全绿、门禁4门全绿、真机冒烟app存活无崩溃。

## 教训
- PRD功能状态长期不更新会误导后续判断——每次功能完成必须同步状态列。
- _titleSpec是MD3/AM播放页标题与形变槽位的统一来源,改副标题在此处改一次即可两处一致。
- 播放页歌词偏移有两套(MD3 _adjustedLyricPosition / AM _lyricOffsetMs),自学习要两处都接。