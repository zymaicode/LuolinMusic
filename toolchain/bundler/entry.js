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
