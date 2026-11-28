# 双源tab置顶 + 专辑/歌手/歌词洛林评估（2026-11-28）

## 已完成：双源tab滑动置顶
搜索页酷狗源/洛林源分段原随列表滚走。改为 headerSliverBuilder 里 SliverPersistentHeader(pinned:true) + _SourceSwitcherDelegate；_sourceWrapped 移除内部分段。真机下滑8次验证控件始终在顶部。

## 评估结论：洛林原生不支持专辑/歌手/歌词搜索
vendor源码证据：album.js=getAlbumInfo/getAlbumDetail(按id)、singer.js=getInfo/getAlbumList/getSongList(按id)、lyric.js=getLyric(按歌曲取词)——全部无search(text)。tipSearch仅输入补全。详见 testing/test-reports/20261128-lin-album-artist-lyric-eval.md。

## 可选方案（未实施，待YG定）
musicSearch返回含singer/albumName/albumId，可从歌曲结果二次加工聚合成专辑/歌手列表（非原生搜索，覆盖受搜索词限制）。歌词无法聚合。

## 常驻规则
本轮已同步search_page.dart到Rust测试载体，两项目0 error。