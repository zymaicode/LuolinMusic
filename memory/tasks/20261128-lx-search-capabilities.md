# 落雪musicSdk搜索能力盘点 + 歌单搜索接入（2026-11-28）

## 盘点结论（vendor源码确凿证据）
落雪 musicSdk 各平台(kg/kw/tx/wy/mg)的搜索能力：
- **歌曲搜索** musicSearch.search() ✅ 全平台（已接入）
- **歌单搜索** songList.search() ✅ 全平台（此前漏接，本轮补上）
- **专辑/歌手搜索** ❌ vendor无关键词search，只有 album.js/singer.js 的 getInfo/getAlbumList（按id取详情），不支持按名字搜索。
- wy的 eapi /api/cloudsearch/pc 注释列 type码(1单曲/10专辑/100歌手/1000歌单...)但vendor只封装了songList.search(1000)+musicSearch(1)，未暴露专辑/歌手。

## 本轮修复
YG质疑'除歌曲外不支持落雪搜索'——查证后发现歌单其实支持，是我之前结论不完整。接入：
1. toolchain/bundler/entry.js 加 searchPlaylists(platform,keyword)（re-export songList.search）→重建bundle(304.6KB)同步host。
2. runtime.html 加 __linPlaylistSearch 桥。
3. LinRuntime.searchPlaylists + LuolinSearchService.searchPlaylists(并发4平台归一)。
4. search_page 加 _linPlaylists 状态+搜索触发+歌单子页洛林面板(_SearchAlbumCard渲染)。
5. 专辑/歌手/歌词页保持'暂不支持'诚实提示（有vendor源码证据）。

## 常驻规则落实
YG定：主项目推进必须同步Rust测试项目。本轮同步了 search_page/luolin_search_service/lin_runtime/runtime.html/bundle 共5个文件到 flutter-ui-preserved，两项目analyze 0 error。

## 真机验证
搜索qingtian→[LinSearch] 歌单 => 35条 1187ms，无崩溃。歌单页洛林源有真实结果。