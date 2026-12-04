# 修既有测试失败（2026-12-04）

## 起点：全量 56 个失败，门禁只跑 4 个文件所以长期没暴露

## 已修（56 → 48）

### 根因一（系统性，一次修好 3 个文件）：单例构造里起周期定时器
`DesktopLyricService._()` 构造时 `_startNativeSyncProbe()` 起 **5s Timer.periodic**，
而它是进程级单例、永不 dispose。任何只要读一下这个单例的 widget 测试（设置页 initState 就会读）
都会在收尾断言 `!timersPending` 时炸掉。

修法：改为 `startNativeSyncProbe()` 显式启动，由 `main.dart` 在建树后调用。
**生产行为完全等价**（启动流程立即调用），测试不再受污染。另留 `debugStopNativeSyncProbe()` 供测试用。

覆盖：`desktop_mode_toggle_sync_test`、`settings_desktop_search_field_test`、`player_playlist_view_test`。

### 根因二：测试期望过时（非产品 bug）
`settings_two_pane_test` 断言右列宽 == `twoPaneDetailMaxWidth(720)`，实际 1011.08。
查证：`ContentWidth` 早已改为「大屏按可用宽度扩到 92%」（`contentWidthFor`：1099×0.92=1011.08）。
720 已从**硬上限**变成**扩展基准**。测试编码的是旧契约。

修法：测试改为按 `contentWidthFor` 计算期望，并额外断言「大屏必须扩展」以防契约被改回去。

## 剩余 48 个：已分类，未修

| 类别 | 文件 | 现象 |
|---|---|---|
| sqflite 测试替身定时器 | full_player_am_artist_photo | 10s 非周期 timer 来自 `ListenStatsDb.insertRecord`（sqflite-common 的 txn 锁） |
| 颜色数值漂移 | above_lines_played_color | ColorFilter 期望 165/188 vs 实际 194/209（主题色变化） |
| widget 查找为 null | apple_lyrics_view ×2 | `Expected: not null, Actual: null` |
| 设置同步标志 | windows_settings_sync | `Expected: false, Actual: true` |
| 网络依赖 | windows_update_service | 测试里出现 HTTP 503（疑似打真实网络） |
| 横竖屏布局常量 | full_player_landscape_controls（最多） | 布局断言数值与当前实现不符 |
| 阈值边界 | lyric_effect_preview | `Expected: >3, Actual: 3` |

## 建议（下一步）
1. 先修「网络依赖」类（windows_update_service 打真网 = 必然是坏测试，会随机失败）；
2. 再修「颜色/布局常量漂移」类：逐个判定是**产品有意变更**还是**回归**，前者改测试、后者改代码；
3. `!timersPending` 类统一加 `debugStop*` 或补 pump 时长；
4. **把全量测试纳入门禁**（或至少纳入 CI 夜间跑），否则修完还会再烂。