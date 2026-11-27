# UI交互流畅度打磨（2026-11-27）

## 背景
YG要求：不发布、继续打磨UI交互，聚焦三场景——点击搜索框后所有交互、洛林歌曲播放页、极端操作流畅度。

## 已做优化（代码层，0 error+构建装机成功）
1. 搜索输入重建优化（search_page.dart）：_onSearchInputChanged 原来每次输入都 setState 重建整页（NestedScrollView+SearchBar+结果列表，IME卡顿源）。改为条件 setState——只在空↔非空边界、结果态→输入边界重建；建议态连续输入不重建（建议列表由 provider notify 刷新）。加 _hadInput/_lastInput 状态判断。
2. 切歌防抖（player_provider.dart）：next()/previous() 无防抖，快速连点会并发取链（洛林WebView dispatch+酷狗API）造成卡顿。加 _lastSwitchAt + _shouldDebounceSwitch()，350ms 内重复切歌忽略。

## 分析但未改（风险/收益权衡）
- 搜索页 build 顶层 context.watch<KugouProvider>()（provider 89处notify）会导致任何notify重建搜索页——上游设计,改动风险大,本轮不动。
- 洛林歌词走酷狗getLyric用歌名搜索(内核无lyric action)——架构既定,非卡顿优化范围。
- LinDiscArtwork didUpdateWidget用Map引用比较,但copyWith仅8处且保留musicInfo引用,不会频繁误触发——非问题。

## 验证
flutter analyze lib/ 0 error；APK构建成功(183.8MB)装机无崩溃；搜索页真机显示正常。真机坐标漂移导致输入未命中输入框,交互手感需YG体验确认。