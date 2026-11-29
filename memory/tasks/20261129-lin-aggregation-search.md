# 洛林专辑/歌手/歌词二次加工聚合（2026-11-29）

## 背景
YG要求实现昨天评估的二次加工聚合方案。落雪vendor原生不支持专辑/歌手/歌词关键词搜索（见20261128-lin-album-artist-lyric-eval.md），但从歌曲搜索结果可聚合。

## 实现（search_page.dart，零额外WebView请求）
数据源于 _linResults（歌曲搜索结果，linMusicInfo含singer/albumName/albumId/hash/img）：
1. _aggregateLinAlbums()：按 albumId 分组去重，每组一张 _SearchAlbumCard(name=albumName,artist=N首·洛林聚合,cover=组内封面)。
2. _aggregateLinArtists()：按 singer 分组，ListTile(person头像,name=歌手,subtitle=N首·洛林聚合)。无酷狗artistId故不进详情页。
3. _aggregateLinLyrics()：复用歌曲结果，subtitleOverride标注'歌词请在播放页查看·洛林聚合'（vendor getLyric需先有歌曲，无按文本搜歌能力）。
4. _buildLinSourcePanel 分支：typeIndex 1/2/4 用聚合；0歌曲3歌单仍是原生。fallback文案改为'洛林源暂无相关内容'。

## 诚实标注
UI 明确标注'洛林聚合'，聚合覆盖受搜索词范围限制（搜晴天只能聚合出唱过晴天的歌手/专辑，非全库）。这是二次加工，非落雪原生搜索。

## 常驻规则
已同步 search_page.dart 到 Rust 测试载体，两项目 analyze 0 error。

## 验证
两项目0 error、APK构建成功装机无崩溃。真机自动化坐标操作遇到屏幕休眠/状态丢失，聚合页手感需YG实际体验确认。