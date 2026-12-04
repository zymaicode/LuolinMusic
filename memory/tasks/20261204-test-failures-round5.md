# 第五轮：56 → 4（2026-12-04）

## 关键教训：我把 12 个「打包成一个产品决策」是错的
实际是三类完全不同的原因，其中 8 个是测试侧缺陷、可修。

### 共因 1：假对象缺 `linFailureOf`（修掉 4 个）
`SongListItem` 现在会读洛林失败文案（`PlayerProvider.linFailureOf`），
但 `test/` 下 **7 个** `implements PlayerProvider` 的假对象一个都没实现它 →
`noSuchMethod` 抛 `NoSuchMethodError`，整页 build 失败。
修法：给 6 个假对象补 `String? linFailureOf(String songId) => null;`。
受影响：folder_detail_navigation(1)、local_music_cold_start_focus(3)。

### 共因 2：`SwitchListTile` 不再唯一（修掉 4 个）
扫描菜单新增了「只扫描指定文件夹」开关，与「过滤不超过 60 秒的音频」并存 →
`find.byType(SwitchListTile)` 命中 2 个 → `Bad state: Too many elements`。
修法：`find.widgetWithText(SwitchListTile, '过滤不超过 60 秒的音频')`。
受影响：library_header_layout(3)、local_music_controls(1)。

## 剩余 4 个：真正的产品决策
`local_fm_visual_alignment_test` × 4（视口 900x420 / 720x360 / 1200x800 / 900x420+安全区）
断言 `switches.left > hero.right`（横屏时推荐控制位于封面右侧**并排**），
而 `PersonalFmPage._buildRecommendationBody` 是**纯垂直 Column**（封面→控制→队列）。
并排版式从未实现过。补实现=UI 工程；改断言=丢失能力信号 → 需 YG 定。

## 现状
全量：5406 通过 / 29 跳过 / 4 失败，耗时 3 分 21 秒。快门禁 40 秒。