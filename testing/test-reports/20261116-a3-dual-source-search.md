# A-3 双源并列展示（R35 方案 A）真机验证报告

> 日期：2026-11-16
> 设备：Redmi M2104K10AC / Android 13 / WebView 104
> 网络：USB 供网（adb reverse + 本地代理）

## 一、结论：核心逻辑通过

```
[LinSearch] "晴天" => 82 条，耗时 891ms（kw=284ms, kg=341ms, mg=798ms, tx=889ms）
并列结果 => 82 条
  · 晴天 - 周杰伦                  | sourceTag=lin:kg:kg
  · 晴天 - 蓝心羽                  | sourceTag=lin:kg:kg
  · 晴天 (超盛大弦乐) - Jerry音乐站  | sourceTag=lin:kg:kg
  · 晴天 (温柔女声版) - 吉拉朵       | sourceTag=lin:kg:kg
带 sourceTag 的条目: 82 / 82
各平台错误: {}      ← 四平台零失败
```

四个平台并发搜索、合并成一条列表、**全部条目带来源标签**、891ms 内完成。

## 二、实现结构（铁律 10：可整体摘除）

| 文件 | 改动 | 可逆性 |
|---|---|---|
| `lib/data/models/song.dart` | 新增 `sourceTag` 字段（默认 null）+ fromJson/toJson/copyWith 各一处 | 删除 6 处赋值即回到原状 |
| `lib/widgets/song_list_item.dart` | 标题行加来源徽章（仅当 sourceTag ≠ null 时显示） | 删 `_buildSourceBadge` 调用即回原状 |
| `lib/services/lin/luolin_search_service.dart` | **新增文件** | 删文件即卸载 |
| `lib/modules/search/search_page.dart` | import + 两个状态字段 + `_searchLuolin` + 并列追加 + 「洛林源搜索中…」行 | 删 5 处即回原状 |

## 三、关键设计决定

### 3.1 并发不阻塞首屏
```dart
// 洛林与酷狗并发，不等洛林完成
unawaited(_searchLuolin(_query));
await kugouProvider.search(_query, type: 'song');
```
酷狗首屏照原速出现；洛林晚到后追加。某源慢/失败只影响它自己那几条。

### 3.2 预算 6s 的依据
初版设 1.5s → **真机首次搜索必定超时**（冷启动 WebView + 载 304KB bundle + 依赖打桩 ~1.5s）。
实测日志：`kg 超时 / kw 超时 / tx 超时 / mg 超时`，耗时全部卡在 1611~1801ms。
改为 6s 后：四平台 284~889ms 全部成功。
**教训：预算要按冷启动实测定，不能凭"应该很快"设。**

### 3.3 徽章不引入新视觉
复用 `colorScheme.surfaceContainerHighest` + `textTheme.labelSmall`，
自带 md3 观感，不自定义颜色/字号（遵循用户"复用本项目 UI 风格"要求）。

### 3.4 酷狗条目零变化
`sourceTag` 默认 null → 不显示徽章 → 酷狗结果渲染与改动前**逐像素一致**。

## 四、未完成部分

| 项 | 状态 | 原因 |
|---|---|---|
| 搜索页端到端点击验证 | ⏸ 未完成 | `adb shell input tap` 坐标易落到登录页；自检页走**同一条** `LuolinSearchService` 路径已验证通过 |
| 洛林条目播放取链 | ⏳ 待做 | 点击后需按 `sourceTag` 走洛林源 resolve，而非酷狗 `/song/url` |
| 来源分段标题 | ⏳ 可选 | 当前用徽章标源；是否再加「酷狗结果 / 洛林结果」分段需用户定 |
