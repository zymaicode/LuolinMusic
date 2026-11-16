# 教训：God object 多站点改造的三个坑（T-085，2026-11-16）

## 坑1：交接记录的落点是错的——必须自己深核到代码
- 交接记录与 TRD §37.2 都说 T-085 落点在 _resolvePlaybackUrlImpl 附近。
- 实读发现：该函数对 song.isOnline 直接 return song.url（player_provider.dart:7620），**根本不取链**。
- 真正取链在 14 处 getSongUrlWithFallback。
- **规则**：改 God object 前，先 grep 所有同类调用点，画出「主入口 + 边缘路径」全景，不要信文档的落点描述。文档与代码冲突 → 按 CLAUDE §6.3E 停手报告。

## 坑2：主路径通了 ≠ 全链路通——边缘路径遗漏造成 51 次连锁
- 第一版只改了 3 条主入口，真机点洛林条目仍触发 51 次 next() 连锁切歌、102~134 条 LinPlay 刷屏。
- 根因：playOnlinePlaylist 有**两个同构取链块**，只改到其中一个；还有 _prefetchPlaylistSong、CDN 恢复、音质切换、删除重建、crossfade、automix 共 7 处未分流。
- 定位方法：adb logcat 看 [D切歌] next 的调用来源（时间戳+index），反推哪个入口在跳歌；grep 所有 await next( 和 getSongUrlWithFallback。
- **规则**：跨切面改动（分流/filter/埋点）必须枚举全部调用点逐一确认，不能只改「用户点得到的那条」。

## 坑3：tools.edit 同构块匹配多次 + 大文件行号漂移
- old_string 在 8153 行文件里常匹配 2~N 次，edit 报 matched N times。
- 对策：带**独特前导上下文**区分（try { await _ensureApiServerReady(); vs } else { await ...），或用整段大块（含 song.id vs _currentSong!.id 差异）匹配。
- 大块替换后旧代码残留会造成重复声明（两行 final resolvedSong）——**改完必须 read 回该块核对**，不能只看 edit OK。
- 每次 edit 让后续行号漂移，grep 重定位后再改下一处，别用旧行号。
- 遵守 AGENT §4.1：>500 行只用 edit，绝不整文件 write。

## 坑4：真机状态污染干扰验证
- 队列会持久化；误点一首歌/搜索后冷启动恢复继续取链，产生酷狗错误条+迷你播放器，污染验证日志。
- 对策：验证前 adb shell pm clear <pkg> 清数据（代价：重走 onboarding），或至少 force-stop + logcat -c；用时间戳区分「本次点击」与「残留恢复」日志。

## 跨 realm 类型判定（复用 AGENT §9.1）
- 若洛林取链真跑起来（源脚本加载后），留意 instanceof ArrayBuffer 在 WebView 恒 false 的旧坑。