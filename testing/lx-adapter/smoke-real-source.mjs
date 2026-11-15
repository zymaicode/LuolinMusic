// 端到端：社区源 → 取链 → 验证直链可访问
// 运行：node --import ./register.mjs smoke-real-source.mjs [sourceName]
// 说明：搜索用 vendored 落雪 kg（已验证）；取链用社区源脚本（沙箱内运行）。

import { fetchScript, validateScript } from './runtime/loader.mjs'
import { runSourceScript } from './runtime/host.mjs'
import kgSearch from './vendor/lx-kernel-desktop/utils/musicSdk/kg/musicSearch.js'

process.on('unhandledRejection', (e) => console.log('[warn] rejection: ' + (e && e.message ? e.message : e).toString().slice(0, 100)))

const BASE = 'https://raw.githubusercontent.com/pdone/lx-music-source/main'
const NAMES = process.argv.slice(2).length ? process.argv.slice(2) : ['huibq', 'juhe', 'changqing', 'lx']

// 1) 真实搜索（落雪 kg），得到 LX 格式歌曲
const res = await kgSearch.search('晴天 周杰伦', 1, 5)
const song = res.list.find((s) => s._types && s._types['128k']) || res.list[0]
console.log('search: ' + song.name + ' / ' + song.singer + ' hash=' + song.hash + ' qualitys=' + Object.keys(song._types || {}).join(','))

// 2) 转成源脚本期望的旧版结构（对齐 common/utils/tools.ts:58 toOldMusicInfo）
const oldInfo = {
  name: song.name,
  singer: song.singer,
  source: 'kg',
  songmid: song.songmid,
  interval: song.interval,
  albumName: song.albumName,
  img: '',
  typeUrl: {},
  albumId: song.albumId,
  types: song.types,
  _types: song._types,
  hash: song.hash,
  albumAudioId: song.albumAudioId,
}

for (const name of NAMES) {
  const url = BASE + '/' + name + '/latest.js'
  let host
  try {
    const { text } = await fetchScript(url, { timeoutMs: 25000 })
    const meta = validateScript(text)
    host = runSourceScript(text, { scriptInfo: meta.info })
    const info = await Promise.race([host.waitInited(), new Promise((_, rj) => setTimeout(() => rj(new Error('init timeout')), 4000))])
    if (!info.sources || !info.sources.kg) { console.log(name + ': 不支持 kg，跳过'); continue }
    const q = (info.sources.kg.qualitys || [])[0] || '128k'
    const t0 = Date.now()
    const out = await Promise.race([
      host.dispatch({ source: 'kg', action: 'musicUrl', info: { type: q, musicInfo: oldInfo } }),
      new Promise((_, rj) => setTimeout(() => rj(new Error('dispatch timeout 20s')), 20000)),
    ])
    const ms = Date.now() - t0
    const u = out && out.data && out.data.url
    console.log(name + ': URL=' + String(u).slice(0, 110) + ' (' + ms + 'ms, quality=' + q + ')')
    // 3) 验证直链可访问（只看首字节，不下载）
    try {
      const head = await fetch(u, { method: 'GET', headers: { Range: 'bytes=0-1023' }, signal: AbortSignal.timeout(15000) })
      const ct = head.headers.get('content-type')
      const len = head.headers.get('content-length')
      console.log('   verify: HTTP ' + head.status + ' content-type=' + ct + ' content-range=' + (head.headers.get('content-range') || '-'))
    } catch (e) {
      console.log('   verify FAILED: ' + e.message)
    }
  } catch (e) {
    console.log(name + ': FAILED ' + (e && e.message ? e.message : e).toString().slice(0, 120))
    if (e && e.stack) console.log('   stack: ' + e.stack.split('\n').slice(1, 5).join(' | ').slice(0, 400))
  }
}