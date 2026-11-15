// 平台内取链验证：支持 kg / kw 两种平台，避免跨平台映射导致的试听片段
// 运行：node --import ./register.mjs smoke-platform.mjs <platform> <keyword> <quality> <sourceIds...>

import { fileURLToPath } from 'node:url'
import { loadCachedScript } from './runtime/loader.mjs'
import { runSourceScript } from './runtime/host.mjs'
import kgSearch from './vendor/lx-kernel-desktop/utils/musicSdk/kg/musicSearch.js'
import kwSearch from './vendor/lx-kernel-desktop/utils/musicSdk/kw/musicSearch.js'

process.on('unhandledRejection', (e) => console.log('[warn] ' + (e && e.message ? e.message : e)))

const BR = { 3: [0,32,40,48,56,64,80,96,112,128,160,192,224,256,320], 2: [0,8,16,24,32,40,48,56,64,80,96,112,128,144,160] }
const SR = { 3: [44100,48000,32000], 2: [22050,24000,16000], 0: [11025,12000,8000] }
const cacheDir = fileURLToPath(new URL('./.cache/sources', import.meta.url))

function analyze(buf) {
  let offset = 0
  if (buf.slice(0,3).toString() === 'ID3') {
    offset = 10 + (((buf[6]&0x7f)<<21)|((buf[7]&0x7f)<<14)|((buf[8]&0x7f)<<7)|(buf[9]&0x7f))
  }
  let pos = offset, frames = 0, first = null, sr = 0, samples = 0
  while (pos + 4 <= buf.length) {
    if (buf[pos] !== 0xff || (buf[pos+1] & 0xe0) !== 0xe0) { pos++; continue }
    const b1 = buf[pos+1], b2 = buf[pos+2], b3 = buf[pos+3]
    const versionId = (b1>>3)&3, layer = (b1>>1)&3
    const brIdx = (b2>>4)&0xf, srIdx = (b2>>2)&3, padding = (b2>>1)&1
    if (layer !== 1 || brIdx === 0 || brIdx === 15 || srIdx === 3) { pos++; continue }
    const bitrate = BR[versionId === 3 ? 3 : 2][brIdx]
    const sampleRate = SR[versionId][srIdx]
    const frameLen = Math.floor((versionId === 3 ? 144 : 72) * bitrate * 1000 / sampleRate) + padding
    if (!first) first = { bitrate, sampleRate, channelMode: (b3>>6)&3 }
    sr = sampleRate; samples += versionId === 3 ? 1152 : 576; frames++; pos += frameLen || 1
  }
  return { first, frames, durationSec: sr ? samples / sr : 0 }
}

const platform = process.argv[2] || 'kw'
const keyword = process.argv[3] || '晴天 周杰伦'
const wantQ = process.argv[4] || '128k'
const sources = process.argv.slice(5).length ? process.argv.slice(5) : ['builtin:huibq', 'builtin:ikun']

function parseInterval(v) {
  if (typeof v === 'number') return v
  if (typeof v !== 'string') return 0
  const m = /^(\d+):(\d+)$/.exec(v.trim())
  return m ? Number(m[1]) * 60 + Number(m[2]) : 0
}

const searcher = platform === 'kg' ? kgSearch : kwSearch
const res = await searcher.search(keyword, 1, 5)
const song = res.list.find((s) => s._types && Object.keys(s._types).length) || res.list[0]
console.log('platform=' + platform + ' song=' + song.name + ' / ' + song.singer + ' interval=' + (song._interval || parseInterval(song.interval)) + 's')

for (const src of sources) {
  const script = await loadCachedScript(cacheDir, src)
  if (!script) { console.log(src + ' | ❌ 无缓存'); continue }
  let host
  try { host = runSourceScript(script, { scriptInfo: { name: src } }) } catch (e) { console.log(src + ' | ❌ load: ' + String(e.message).slice(0,50)); continue }
  let api
  try { api = await Promise.race([host.waitInited(), new Promise((_, rj) => setTimeout(() => rj(new Error('init timeout')), 4000))]) }
  catch (e) { console.log(src + ' | ❌ init: ' + String(e.message).slice(0,50)); continue }
  if (!api.sources || !api.sources[platform]) { console.log(src + ' | ❌ 不支持 ' + platform); continue }
  const availQ = api.sources[platform].qualitys || []
  const q = availQ.includes(wantQ) ? wantQ : (availQ[0] || '128k')
  const oldInfo = {
    name: song.name, singer: song.singer, source: platform, songmid: song.songmid,
    interval: song.interval, albumName: song.albumName, img: '', typeUrl: {},
    albumId: song.albumId, types: song.types, _types: song._types,
  }
  if (platform === 'kg') { oldInfo.hash = song.hash; oldInfo.albumAudioId = song.albumAudioId }
  let url
  try {
    const out = await Promise.race([
      host.dispatch({ source: platform, action: 'musicUrl', info: { type: q, musicInfo: oldInfo } }),
      new Promise((_, rj) => setTimeout(() => rj(new Error('dispatch timeout 20s')), 20000)),
    ])
    url = out.data.url
  } catch (e) { console.log(src + ' | ❌ dispatch: ' + String(e.message).slice(0,60)); continue }
  try {
    const r = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0' }, signal: AbortSignal.timeout(30000) })
    const buf = Buffer.from(await r.arrayBuffer())
    const a = analyze(buf)
    const expect = Math.round(song._interval || parseInterval(song.interval) || 0)
    const diff = Math.abs(Math.round(a.durationSec) - expect)
    const tag = diff <= 5 ? '✅ 完整' : '⚠️ 不完整'
    console.log(src + ' | ' + tag + ' | ' + q + ' | ' + buf.length + 'B | ' + Math.round(a.durationSec) + 's / ' + expect + 's' + (a.first ? (' | ' + a.first.bitrate + 'kbps ' + a.first.sampleRate + 'Hz') : ''))
  } catch (e) { console.log(src + ' | ❌ download: ' + String(e.message).slice(0,60)) }
}