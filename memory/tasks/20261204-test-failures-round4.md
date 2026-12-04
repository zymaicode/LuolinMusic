# 测试失败修复 第四轮（2026-12-04）56 → 15

## 修的 8 个
1. **spectrum_service（真 bug）**：`didChangeAppLifecycleState` 对 resumed→inactive 也走「恢复+重绑」，
   叠加停滞降级那次 = 原生 start 打 3 发（应为 2）。改为仅「非前台→前台」才重绑；inactive 只更新 _foreground。
2. **windows_player_tab_switch**：源码文本断言写死 `\n`，Windows 检出是 CRLF → 读完统一 replaceAll('\r\n','\n')。
3. **route_wallpaper_single_layer**：现设计只有全局一层（app.dart），路由级那层已移除；旧断言要 3 层 → 改为守「任何时刻只有一层」。
4. **windows_update_dialog**：我自己改名（MD3Music→洛林音乐）后测试仍找旧文案 → 同步测试。
5. **sleep_timer_sheet**：「应用」按钮已按设计移除（输入实时生效），启动计时改由点表盘中央 → 测试走真实路径。
6. **explore_sections_cover_hero**：NewAlbumBrowsePage 新增 PlayerProvider 依赖（迷你播放器占位），测试 _host 缺它 → 整页 ProviderNotFound，0 张卡。补 Provider + import。
7. **page_desktop_lyric_dedup**：`setLockScreenLyricEnabled(false)` 不足以让 _tickNeeded() 归假，残留 ticker → 收尾加 debugStopAllTimers()。
8. **caption_hover / dlna / context_menu_guard**（上轮）见 round3 记录。

## 剩余 15 的分层
- **12 个 library/*** ：等产品决策（横屏并排版式要不要）。`_buildRecommendationBody` 是纯垂直 Column，
  测试要的是「控制在封面右侧」的并排版式，从未实现过。补实现=UI 工程；改断言=丢失能力信号。
- **3 个 full_player_landscape_controls（Zen 长按）**：单跑该文件 68 全过，仅全量跑失败 →
  2.4s 长按 § 负载下时序敏感，属 flaky，非产品缺陷。

## 教训
「测试写死当时的常数/文案/行尾/依赖集合」是主因。凡是能与产品源码共享的来源（函数、实际生效值、常量），
都不要在测试里抄第二份。