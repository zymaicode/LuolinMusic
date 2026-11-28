// 洛林运行时：musicSdk 打包入口（只 re-export，不改 vendor 源码）
//
// 目的：把落雪 musicSdk 的**搜索能力**带进 Android WebView。
// 上游 {@renderer/store} / {@renderer/utils} 等由 esbuild alias 替换为 shim。

import kgIndex from '../../testing/lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/kg/index.js'
import kwIndex from '../../testing/lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/kw/index.js'
import txIndex from '../../testing/lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/tx/index.js'
import wyIndex from '../../testing/lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/wy/index.js'
import mgIndex from '../../testing/lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/mg/index.js'

export const sources = {
  kg: kgIndex,
  kw: kwIndex,
  tx: txIndex,
  wy: wyIndex,
  mg: mgIndex,
}

/** 统一搜索入口：调各平台的 musicSearch.search */
export async function search(platform, keyword, page = 1, limit = 30) {
  const s = sources[platform]
  if (!s || !s.musicSearch) throw new Error('platform not supported: ' + platform)
  const res = await s.musicSearch.search(keyword, page, limit)
  return res
}

/**
 * [Luolin] 智能导入：调各平台的 songList.getListDetail 解析歌单。
 * 只 re-export vendor 已有能力（sources[p].songList 在各 index.js 已导出），不改源码（铁律8）。
 */
export async function getPlaylist(platform, id) {
  const s = sources[platform]
  if (!s || !s.songList || typeof s.songList.getListDetail !== 'function') {
    throw new Error('platform not supported for playlist: ' + platform)
  }
  const res = await s.songList.getListDetail(id)
  return res
}
/**
 * [Luolin] 封面补取：调各平台的 getPic（vendor index.js 已有，只 re-export）。
 * 落雪搜索结果常无 img，用此按平台补真实封面（铁律8：不改 vendor 源码）。
 */
export async function getPic(platform, songInfo) {
  const s = sources[platform]
  if (!s || typeof s.getPic !== 'function') throw new Error('getPic not supported: ' + platform)
  return await s.getPic(songInfo)
}

/**
 * [Luolin] 歌单搜索：调各平台 songList.search（vendor 已有，只 re-export）。
 */
export async function searchPlaylists(platform, keyword, page = 1, limit = 20) {
  const s = sources[platform]
  if (!s || !s.songList || typeof s.songList.search !== 'function') {
    throw new Error('playlist search not supported: ' + platform)
  }
  return await s.songList.search(keyword, page, limit)
}
