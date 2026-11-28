# UI交互打磨第二天：极端操作竞态修复（2026-11-28）

## 背景
延续11-27 UI打磨（搜索输入条件setState+切歌防抖），继续处理极端操作流畅度。

## 已做
1. 搜索提交防重（search_page.dart）：_performSearch 加 _searchInFlight，同词正在搜索时忽略重复提交（快速连点历史/热搜→避免多次并发洛林WebView dispatch+酷狗API）。
2. 洛林结果串词竞态修复：_searchLuolin 加 _currentLinQuery 归属词校验，旧词结果/异常晚到时丢弃，防止快速切词时旧结果串入新词（既是bug也是卡顿源）。

## 分析 but 未改
- 播放请求代次校验(_isPlaybackRequestCurrent 103处)已完善，切歌取链竞态已防护(T-085)。
- 快速滚动列表用ListView.builder懒加载，上游通用组件，非洛林耦合引入。
- 搜索页顶层watch(provider 89处notify)是上游设计，改动风险大。

## 验证
analyze 0 error；APK构建成功(183.8MB)装机无崩溃。此前已push的commit：174475c(11-27搜索输入+切歌防抖)。