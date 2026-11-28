# 落雪源专辑/歌手/歌词搜索能力评估（2026-11-28）

## 结论：洛林源原生**不支持**这三个类型的关键词搜索（vendor 源码确凿证据）

### 专辑
- kg/album.js 仅 getAlbumInfo / getAlbumDetail（按 id 取详情）
- kw/album.js、mg/album.js 同为详情能力
- **无 search(text)** —— 无法按专辑名搜。

### 歌手
- kg/singer.js：getInfo / getAlbumList / getSongList / filterAlbumList（全部按 id）
- tx/singer.js、wy/singer.js 同结构
- **无 search(text)** —— 无法按歌手名搜。

### 歌词
- kg/kw/tx/mg/lyric.js 仅 getLyric（按歌曲取歌词文本）
- wy/lyric.js 是 getLyric 的别名
- **无 search(text)** —— 无法按歌词文本反查歌曲（酷狗歌词 tab 那种能力）。

### 补充
- tipSearch.js 有 tipSearchBySong/search，但那是输入补全建议词，不是专辑/歌手结果。
- wy 的 eapi /api/cloudsearch/pc 注释列 type 码(1单曲/10专辑/100歌手/1000歌单...)，但 vendor 只封装了 musicSearch(1) 与 songList.search(1000)，未暴露专辑/歌手。

## 可行的替代方案（非原生搜索，需 YG 定夺，未实施）
musicSearch 返回含 singer / albumName / albumId / hash 字段。可对外返回歌曲结果做**二次加工**：
- 专辑页洛林区：把 4 平台歌曲结果按 albumId 分组去重 → 专辑卡片列表。
- 歌手页洛林区：按 singer 分组去重 → 歌手卡片列表。
- 这是'从歌曲结果聚合'而非'落雪专辑/歌手搜索'，覆盖范围受搜索词制约（例如搜'晴天'只能聚合出唱过晴天的歌手，不是全库歌手搜索）。
- 歌词页无法聚合（歌曲结果无歌词文本，getLyric 需先有歌曲）。

## 本轮已完成
双源 tab 改 pinned Sliver（SliverPersistentHeader + _SourceSwitcherDelegate），下滑始终置顶。真机下滑8次验证控件仍在顶部。
文案同步更新为'当前歌曲/歌单页提供洛林结果'。