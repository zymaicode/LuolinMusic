# 搜索结果改为双源分段（2026-11-28）

## YG需求
原搜索是酷狗结果全在上、洛林结果 append 在下（混在一个列表）。改为每个搜索类型子页（歌曲/专辑/歌手/歌单/歌词）下分'酷狗源/洛林源'两个分区。

## 实现（search_page.dart）
1. 加 _sourceTabIndex(0=酷狗1=洛林)+_buildSourceSwitcher(两个圆角分段按钮)。
2. 加 _PageKey + _sourceWrapped(key,typeIndex,kugouChild)：每个类型子页顶部统一加源分段控件，酷狗源显示原结果，洛林源显示对应面板。
3. _buildLinSourcePanel：歌曲页显示 _linResults（真实洛林结果），其余4类型诚实提示'洛林音源暂不支持该类型搜索'（落雪内核只有musicSearch，无专辑/歌手/歌单搜索——不虚构能力）。
4. _buildSongResults 按 _sourceTabIndex 分流，酷狗/洛林各自独立列表，不再 append 混排。
5. 切类型tab时 _sourceTabIndex 重置0。

## 常驻规则（YG 2026-11-28）
已存长期memory：每次推进主项目 testing/android-host/md3Music，必须同步推进 Rust 测试项目 testing/android-rust-full-migration/flutter-ui-preserved。本轮已同步 search_page.dart。

## 真机验证
搜索qingtian→类型tab下有'酷狗源/洛林源'分段；点洛林源→蓝色高亮切换，列表变洛林结果每条带'洛林·KG'徽章，真实封面(getPic)，第一首有播放动画。切换完美生效。

## 验证
两项目analyze均0 error、APK构建装机无崩溃、门禁4门全绿。