// 多源并行 + 健康度 + 熔断 验证
// 运行：node --import ./register.mjs smoke-resolver.mjs

import { fileURLToPath } from 'node:url'
import { readManifest, ensureAll } from './runtime/source-manager.mjs'
import { createHealth } from './runtime/health.mjs'
import { createResolver, DEFAULTS } from './runtime/url-resolver.mjs'
import kwSearch from './vendor/lx-kernel-desktop/utils/musicSdk/kw/musicSearch.js'

process.on('unhandledRejection', (e) => console.log('[warn] ' + (e && e.message ? e.message : e)))

const manifestPath = fileURLToPath(new URL('./config/builtin-sources.json', import.meta.url))
const cacheDir = fileURLToPath(new URL('./.cache/sources', import.meta.url))
const healthFile = fileURLToPath(new URL('./.cache/health.json', import.meta.url))

function parseInterval(v) {
  if (typeof v === 'number') return v
  if (typeof v !== 'string') return 0
  const m = /^(\d+):(\d+)$/.exec(v.trim())
  return m ? Number(m[1]) * 60 + Number(m[2]) : 0
}

const manifest = await readManifest(manifestPath)
const loaded = await ensureAll(manifest, { cacheDir, concurrency: 2 })
const sources = loaded.filter((s) => s.script).map((s) => ({
  id: s.id, name: s.name, script: s.script, meta: s.meta,
  weight: s.id.includes('huibq') ? 100 : 50,   // 简化权重：huibq 优先
  enabled: true,
}))
console.log('ready sources: ' + sources.map((s) => s.id).join(', '))

const health = createHealth({ file: healthFile, opts: { cooldownMs: 30 * 1000 } })
await health.load()
const resolver = createResolver({ health, sources, log: (m) => console.log('   [resolver] ' + m) })

const res = await kwSearch.search('晴天 周杰伦', 1, 5)
const song = res.list.find((s) => s._types && Object.keys(s._types).length) || res.list[0]
const expect = song._interval || parseInterval(song.interval)
console.log('song: ' + song.name + ' / ' + song.singer + ' (' + expect + 's)')

const musicInfo = {
  name: song.name, singer: song.singer, source: 'kw', songmid: song.songmid,
  interval: song.interval, albumName: song.albumName, img: '', typeUrl: {},
  albumId: song.albumId, types: song.types, _types: song._types,
}
const req = { platform: 'kw', quality: '128k', musicInfo, expectedDurationSec: expect }

console.log('--- 第 1 轮：多源并行 ---')
const r1 = await resolver.resolve(req)
if (r1.ok) console.log('WINNER: ' + r1.winner.source + ' | ' + r1.winner.probe.bitrate + 'kbps ' + r1.winner.probe.sampleRate + 'Hz | ' + Math.round(r1.winner.probe.durationSec) + 's | ' + r1.winner.ms + 'ms')
else console.log('全部失败')
for (const t of r1.tried) console.log('   ' + t.source + ' | ' + (t.ok ? 'OK' : t.kind + ': ' + t.reason))

console.log('--- 健康度快照 ---')
for (const h of health.snapshot()) console.log('   ' + h.provider + '|' + h.platform + ' ok=' + h.ok + ' fail=' + h.fail + ' 连败=' + h.consecutiveFail + ' 熔断=' + h.circuit + (h.lastError ? (' err=' + h.lastError.slice(0, 40)) : ''))

console.log('--- 第 2 轮：模拟失败源被熔断 ---')
for (const bad of ['builtin:ikun', 'builtin:sixyin', 'builtin:changqing']) {
  for (let i = 0; i < 3; i++) health.recordFail(bad, 'kw', 'NET', 'simulated')
}
await health.persist()
const r2 = await resolver.resolve(req)
if (r2.ok) console.log('WINNER: ' + r2.winner.source)
else console.log('全部失败')
console.log('   本轮实际尝试: ' + r2.tried.map((t) => t.source).join(', ') || '(无)')

console.log('--- 第 2 轮健康度 ---')
for (const h of health.snapshot()) console.log('   ' + h.provider + '|' + h.platform + ' 熔断=' + h.circuit + ' 连败=' + h.consecutiveFail)
