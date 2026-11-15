// 取链编排器：多源并行 + 内容级校验 + 健康度 + 熔断
// 对应 TRD §7.2（探测预算）、§7.6（内容校验）、§27（取链源选择）

import { runSourceScript } from './host.mjs'

export const DEFAULTS = {
  concurrency: 3,
  perAttemptTimeoutMs: 3500,   // 实测单源 dispatch 约 1.9s，800ms 不现实（见 R30）
  overallTimeoutMs: 6000,
  durationToleranceSec: 5,
}

const BR = { 3: [0,32,40,48,56,64,80,96,112,128,160,192,224,256,320], 2: [0,8,16,24,32,40,48,56,64,80,96,112,128,144,160] }
const SR = { 3: [44100,48000,32000], 2: [22050,24000,16000], 0: [11025,12000,8000] }

// 用 Range 取前若干字节，解析首帧码率 → 结合 content-length 估算时长（低成本校验）
export async function probeMedia(url, { timeoutMs = 8000, fetchImpl = globalThis.fetch } = {}) {
  const res = await fetchImpl(url, {
    headers: { Range: 'bytes=0-16383', 'User-Agent': 'Mozilla/5.0' },
    signal: AbortSignal.timeout(timeoutMs),
  })
  const buf = Buffer.from(await res.arrayBuffer())
  const total = Number((res.headers.get('content-range') || '').split('/')[1] || res.headers.get('content-length') || buf.length)
  let offset = 0
  if (buf.slice(0, 3).toString() === 'ID3') {
    offset = 10 + (((buf[6]&0x7f)<<21)|((buf[7]&0x7f)<<14)|((buf[8]&0x7f)<<7)|(buf[9]&0x7f))
  }
  for (let pos = offset; pos + 4 <= buf.length; pos++) {
    if (buf[pos] !== 0xff || (buf[pos+1] & 0xe0) !== 0xe0) continue
    const b1 = buf[pos+1], b2 = buf[pos+2]
    const versionId = (b1>>3)&3, layer = (b1>>1)&3
    const brIdx = (b2>>4)&0xf, srIdx = (b2>>2)&3
    if (layer !== 1 || brIdx === 0 || brIdx === 15 || srIdx === 3) continue
    const bitrate = BR[versionId === 3 ? 3 : 2][brIdx]
    const sampleRate = SR[versionId][srIdx]
    const durationSec = total * 8 / (bitrate * 1000)
    return { ok: true, httpStatus: res.status, bytes: total, bitrate, sampleRate, durationSec, contentType: res.headers.get('content-type') }
  }
  return { ok: false, httpStatus: res.status, bytes: total, reason: '未找到合法音频帧', contentType: res.headers.get('content-type') }
}

export function createResolver({ health, sources, log = () => {} } = {}) {
  const hosts = new Map()
  function hostFor(src) {
    if (hosts.has(src.id)) return hosts.get(src.id)
    const h = runSourceScript(src.script, { scriptInfo: src.meta ? src.meta.info : { name: src.id } })
    hosts.set(src.id, h)
    return h
  }

  async function attempt(src, req) {
    const t0 = Date.now()
    try {
      const host = hostFor(src)
      const api = await Promise.race([
        host.waitInited(),
        new Promise((_, rj) => setTimeout(() => rj(new Error('init timeout')), 3000)),
      ])
      const cap = api.sources && api.sources[req.platform]
      if (!cap) return { ok: false, kind: 'GONE', reason: '源不支持 ' + req.platform }
      const q = (cap.qualitys || []).includes(req.quality) ? req.quality : (cap.qualitys || [])[0]
      const info = { type: q, musicInfo: req.musicInfo }
      const out = await Promise.race([
        host.dispatch({ source: req.platform, action: 'musicUrl', info }),
        new Promise((_, rj) => setTimeout(() => rj(new Error('dispatch timeout')), DEFAULTS.perAttemptTimeoutMs)),
      ])
      const url = out.data.url
      const probe = await probeMedia(url)
      if (!probe.ok) return { ok: false, kind: 'GONE', reason: '不可识别音频: ' + probe.reason, url, ms: Date.now() - t0 }
      const expect = req.expectedDurationSec || 0
      const diff = expect ? Math.abs(probe.durationSec - expect) : 0
      if (expect && diff > DEFAULTS.durationToleranceSec) {
        return { ok: false, kind: 'GONE', partial: true, reason: '时长不符（' + Math.round(probe.durationSec) + 's vs ' + expect + 's）', url, probe, ms: Date.now() - t0 }
      }
      return { ok: true, url, quality: q, probe, ms: Date.now() - t0, provider: src.id }
    } catch (e) {
      const msg = String(e && e.message ? e.message : e)
      const kind = /timeout/i.test(msg) ? 'NET' : /fetch failed|ENOTFOUND|EAI_AGAIN/i.test(msg) ? 'NET' : /40[13]/.test(msg) ? 'AUTH' : /429/.test(msg) ? 'RATE' : /5\d\d/.test(msg) ? 'SRV' : 'NET'
      return { ok: false, kind, reason: msg.slice(0, 120), ms: Date.now() - t0 }
    }
  }

  // 多源并行，先成功者用；其余取消（此处以丢弃结果代替真取消，脚本侧无副作用）
  async function resolve(req) {
    const candidates = (sources || []).filter((s) => s.enabled !== false)
    const order = candidates.slice().sort((a, b) => (b.weight || 0) - (a.weight || 0))
    const queue = []
    for (const src of order) {
      const st = health ? health.shouldAttempt(src.id, req.platform) : { allow: true }
      if (!st.allow) { log('skip ' + src.id + ': ' + st.reason); continue }
      queue.push(src)
    }
    const results = []
    const started = Date.now()
    while (queue.length) {
      const batch = queue.splice(0, DEFAULTS.concurrency)
      const settled = await Promise.all(batch.map((s) => attempt(s, req).then((r) => Object.assign({ source: s.id }, r))))
      for (const r of settled) {
        results.push(r)
        if (r.ok) {
          if (health) { health.recordOk(r.source, req.platform); await health.persist() }
          return { ok: true, winner: r, tried: results, totalMs: Date.now() - started }
        }
        if (health) { health.recordFail(r.source, req.platform, r.kind, r.reason); await health.persist() }
      }
      if (Date.now() - started > DEFAULTS.overallTimeoutMs) break
    }
    return { ok: false, tried: results, totalMs: Date.now() - started }
  }

  return { resolve, attempt }
}
