# 测试失败修复 第三轮（2026-12-04）

## 现状：56 → 30 → 29
剩余 29 个，已按文件聚类。

## 本轮修的 1 个
`desktop_lyric_startup_test`：`disable()` 在测试环境未必能让 `_tickNeeded()` 归假，
残留 ticker 触发 `!timersPending`。加 `debugStopAllTimers()`（一次性停巡检/ticker/逐行定时器）并在该用例 tearDown 调用。
**先验证了不是我的改动引起**：临时把巡检启动恢复进构造函数，该测试仍失败 → 既有问题。

## 剩余 29 个的聚类与判断

| 簇 | 数量 | 判断 |
|---|---|---|
| `library/*`（local_fm_visual_alignment 4、library_header_layout 3、local_music_cold_start_focus 3、folder_detail_navigation 1、local_music_controls 1） | 12 | **需要产品决策**：测试期望「宽屏下推荐控制位于封面右侧」（`switches.left > hero.right`），但 `PersonalFmPage._buildRecommendationBody` 现在是**纯垂直 Column**，没有横屏并排分支。要么补实现（UI 工程），要么把断言降级为垂直契约（丢失该能力的信号）——这是产品取舍，不擅自决定。 |
| `full_player_landscape_controls` | 5 | 单跑 68 个全过、全量跑失败 → 文件内/进程内**全局状态污染**（`kSymmetricWidePaneEnabled` 等 ValueNotifier 被子用例改动未还原）。需在该文件 setUp 复位全局开关。 |
| `spectrum_service_recovery` | 1 | **疑似真 bug**：恢复期原生 `start` 被调用 3 次（期望 2）。已定位两条恢复入口（停滞降级 385-390、模拟态低频重试 369-376），但未确认第三次来源，不猜。 |
| `dlna_control_url_test` | 1 | 期望抛 FormatException，实际已能解析 → 解析器后来放宽了，需确认是**有意兼容**还是回归。 |
| `windows_caption_hover_test` | 1 | `Expected 0, Actual 214`（hover 偏移量），疑似布局常量漂移。 |
| `text_field_context_menu_guard_test` | 1 | `Expected empty, Actual [...]`，守卫未拦住菜单项，可能是真回归。 |
| 其余单例（route_wallpaper / sleep_timer_sheet / windows_player_tab_switch / explore_sections_cover_hero / windows_update_dialog / page_desktop_lyric_dedup） | 6 | 未逐个诊断 |

## 教训
「测试写死当时的常数」是本轮反复出现的主因（4:6 分栏、0.5 混色、2.0 辉光、10s 超时）。
正确姿势：用**同一个函数/同一个实际生效值**算期望，而不是抄一个数字。