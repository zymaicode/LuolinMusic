// 可播放性验证 v2：取链 → 下载 → 全帧扫描算真实时长 → 与歌曲时长比对
// 运行：node --import ./register.mjs smoke-playable.mjs [source] [keyword] [quality]
// 判定：时长差 >5s 视为「疑似试听片段/截断」，不算可播放

import { fileURLToPath } from 'node:url'
import { loadCachedScript } from './runtime/loader.mjs'
import { runSourceScript } from './runtime/host.mjs'
import kgSearch from './vendor/lx-kernel-desktop/utils/musicSdk/kg/musicSearch.js'

process.on('unhandledRejection', (e) => console.log('[warn] ' + (e && e.message ? e.message : e)))

const sourceName = process.argv[2] || 'builtin:huibq'
const keyword = process.argv[3] || '晴天 周杰伦'
const wantQ = process.argv[4] || '128k'
const cacheDir = fileURLToPath(new URL('./.cache/sources', import.meta.url))

const BR = { 3: [0,32,40,48,56,64,80,96,112,128,160,192,224,256,320], 2: [0,8,16,24,32,40,48,56,64,80,96,112,128,144,160] }
const SR = { 3: [44100,48000,32000], 2: [22050,24000,16000], 0: [11025,12000,8000] }

function analyze(buf) {
  let offset = 0
  if (buf.slice(0,3).toString() === 'ID3') {
    const size = ((buf[6]&0x7f)<<21)|((buf[7]&0x7f)<<14)|((buf[8]&0x7f)<<7)|(buf[9]&0x7f)
    offset = 10 + size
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
    if (!first) first = { versionId, bitrate, sampleRate, channelMode: (b3>>6)&3 }
    sr = sampleRate
    samples += versionId === 3 ? 1152 : 576
    frames++
    pos += frameLen || 1
  }
  return { first, frames, durationSec: sr ? samples / sr : 0 }
}

async function tryOne(sourceId, quality) {
  const script = await loadCachedScript(cacheDir, sourceId)
  if (!script) return { sourceId, ok: false, reason: '无缓存' }
  let host
  try {
    host = runSourceScript(script, { scriptInfo: { name: sourceId } })
  } catch (e) {
    return { sourceId, ok: false, reason: 'load: ' + String(e.message).slice(0, 60) }
  }
  let api
  try { api = await Promise.race([host.waitInited(), new Promise((_, rj) => setTimeout(() => rj(new Error('init timeout')), 4000))]) }
  catch (e) { return { sourceId, ok: false, reason: 'init: ' + String(e.message).slice(0, 60) } }
  if (!api.sources || !api.sources.kg) return { sourceId, ok: false, reason: '不支持 kg' }
  const q = (api.sources.kg.qualitys || []).includes(quality) ? quality : (api.sources.kg.qualitys || [])[0]
  const res = await kgSearch.search(keyword, 1, 5)
  const song = res.list.find((s) => s._types && s._types[q]) || res.list.find((s) => s._types && s._types['128k'])
  if (!song) return { sourceId, ok: false, reason: '搜索无可用音质' }
  const oldInfo = { name: song.name, singer: song.singer, source: 'kg', songmid: song.songmid, interval: song.interval,
    albumName: song.albumName, img: '', typeUrl: {}, albumId: song.albumId, types: song.types,
    _types: song._types, hash: song.hash, albumAudioId: song.albumAudioId }
  const qq = (song._types[q] ? q : '128k')
  let url
  try {
    const out = await Promise.race([
      host.dispatch({ source: 'kg', action: 'musicUrl', info: { type: qq, musicInfo: oldInfo } }),
      new Promise((_, rj) => setTimeout(() => rj(new Error('dispatch timeout 20s')), 20000)),
    ])
    url = out.data.url
  } catch (e) { return { sourceId, ok: false, reason: 'dispatch: ' + e.message.slice(0, 50) } }
  try {
    const r = await fetch(url, { headers: { 'User-Agent': 'Mozilla/5.0', Referer: 'https://www.kuwo.cn/' }, signal: AbortSignal.timeout(30000) })
    const buf = Buffer.from(await r.arrayBuffer())
    const a = analyze(buf)
    const expectSec = Math.round(song._interval || 0)
    const diff = Math.abs(Math.round(a.durationSec) - expectSec)
    return { sourceId, ok: r.ok && diff <= 5, partial: diff > 5, url, bytes: buf.length,
      quality: qq, mpeg: a.first, durSec: Math.round(a.durationSec), expectSec, diff, frames: a.frames,
      reason: diff > 5 ? ('疑似试听/截断：实际 ' + Math.round(a.durationSec) + 's vs 歌曲 ' + expectSec + 's') : '' }
  } catch (e) { return { sourceId, ok: false, reason: 'download: ' + e.message.slice(0, 50) } }
}

const targets = process.argv.slice(5).length ? process.argv.slice(5) : ['builtin:huibq', 'builtin:changqing', 'builtin:sixyin', 'builtin:ikun']
for (const s of targets) {
  const r = await tryOne(s, wantQ)
  if (r.ok) console.log(s + ' | ✅ 可播放 | ' + r.quality + ' | ' + r.bytes + 'B | 实际 ' + r.durSec + 's / 歌曲 ' + r.expectSec + 's | ' + (r.mpeg ? (r.mpeg.bitrate + 'kbps ' + r.mpeg.sampleRate + 'Hz') : ''))
  else if (r.partial) console.log(s + ' | ⚠️ 有音频但不完整 | ' + r.quality + ' | ' + r.bytes + 'B | ' + r.reason)
  else console.log(s + ' | ❌ ' + (r.reason || '失败'))
}