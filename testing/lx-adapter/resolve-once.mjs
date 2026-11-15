// 解析一次，仅输出 URL（供播放验证用）
import { fileURLToPath } from 'node:url'
import { readManifest, ensureAll } from './runtime/source-manager.mjs'
import { createHealth } from './runtime/health.mjs'
import { createResolver } from './runtime/url-resolver.mjs'
import kwSearch from './vendor/lx-kernel-desktop/utils/musicSdk/kw/musicSearch.js'

process.on('unhandledRejection', () => {})
const cacheDir = fileURLToPath(new URL('./.cache/sources', import.meta.url))
const manifest = await readManifest(fileURLToPath(new URL('./config/builtin-sources.json', import.meta.url)))
const loaded = await ensureAll(manifest, { cacheDir, concurrency: 2 })
const sources = loaded.filter((s) => s.script).map((s) => ({ id: s.id, name: s.name, script: s.script, meta: s.meta, weight: s.id.includes('huibq') ? 100 : 50 }))
const health = createHealth({ file: fileURLToPath(new URL('./.cache/health.json', import.meta.url)) })
await health.load()
const resolver = createResolver({ health, sources })

function parseInterval(v) { const m = /^(\d+):(\d+)$/.exec(String(v || '').trim()); return m ? +m[1] * 60 + +m[2] : 0 }
const res = await kwSearch.search(process.argv[2] || '晴天 周杰伦', 1, 5)
const song = res.list.find((s) => s._types && Object.keys(s._types).length) || res.list[0]
const musicInfo = { name: song.name, singer: song.singer, source: 'kw', songmid: song.songmid, interval: song.interval, albumName: song.albumName, img: '', typeUrl: {}, albumId: song.albumId, types: song.types, _types: song._types }
const expect = song._interval || parseInterval(song.interval)
const out = await resolver.resolve({ platform: 'kw', quality: '128k', musicInfo, expectedDurationSec: expect })
if (!out.ok) { console.error('resolve failed'); process.exit(1) }
console.log(JSON.stringify({ url: out.winner.url, via: out.winner.source, durationSec: Math.round(out.winner.probe.durationSec), bitrate: out.winner.probe.bitrate, sampleRate: out.winner.probe.sampleRate }))
