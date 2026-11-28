# 洛林搜索结果封面补取修复（2026-11-28）

## 问题（YG反馈）
搜索后酷狗歌曲自带封面，洛林源歌曲显示单音符占位——落雪搜索结果常无img字段。

## 根因链
1. luolin_search_service._toSong 存 artworkUri=raw['img']，落雪结果常无img→空。
2. runtime.html __linPic 原只调 sdk.sources[platform].getPic（user_api脚本fish/xinghai2无getPic）→返回false。
3. bundle的kg/kw/tx getPic有真实实现，但entry.js没导出getPic顶层函数，__linPic够不到。
4. 即使够得到，kg getPic需audioId/hash字段，归一结构里是albumAudioId——字段不匹配会抛错。

## 修复（全在适配层toolchain，铁律8 vendor零改动）
1. toolchain/bundler/entry.js 加 getPic(platform,songInfo) 导出（只re-export sources[p].getPic）。
2. npm install esbuild + node bundle-musicsdk.js 重建bundle(304KB)，同步到android-host assets。
3. runtime.html __linPic 优先调 bundleGetPic(sdk.getPic)，fallback到脚本源；加字段兼容映射(audioId=albumAudioId||hash, hash=songmid)。
4. search_page._fillLinArtwork 搜索结果回来后对无封面结果并发补取(限前12条,带catch静默)。
5. 同步镜像 testing/lin-android。

## 真机验证
搜索qingtian→88条结果，全部显示真实专辑封面(周杰伦叶惠美/蓝心羽/Jerry音乐站等)，不再单音符。无崩溃。

## 注意
asset改动必须flutter clean后重建才能打包新runtime.html/bundle。