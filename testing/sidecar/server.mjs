// 洛林 sidecar（测试区验证版）：把适配层包成本地 HTTP 服务
// 契约：TRD §4；安全：TRD §13.2（仅 127.0.0.1 + token + 分级）
// 运行：node --import ../lx-adapter/register.mjs server.mjs

import http from 'node:http'
import crypto from 'node:crypto'
import { fileURLToPath } from 'node:url'
import { readManifest, ensureAll } from '../lx-adapter/runtime/source-manager.mjs'
import { createHealth } from '../lx-adapter/runtime/health.mjs'
import { createResolver } from '../lx-adapter/runtime/url-resolver.mjs'
import kgSearch from '../lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/kg/musicSearch.js'
import kwSearch from '../lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/kw/musicSearch.js'

const HOST = '127.0.0.1'
const PORT = Number(process.env.LUOLIN_PORT || 17321)
const TOKEN = process.env.LUOLIN_TOKEN || crypto.randomBytes(16).toString('hex')
const ADAPTER = fileURLToPath(new URL('../lx-adapter/', import.meta.url))
const manifestPath = ADAPTER + 'config/builtin-sources.json'
const cacheDir = ADAPTER + '.cache/sources'
const healthFile = ADAPTER + '.cache/health.json'

const SEARCHERS = { kg: kgSearch, kw: kwSearch }

let sources = []
let health = null
let resolver = null
const startedAt = Date.now()

async function boot() {
  const manifest = await readManifest(manifestPath)
  const loaded = await ensureAll(manifest, { cacheDir, concurrency: 2 })
  sources = loaded.filter((s) => s.script).map((s) => ({
    id: s.id, name: s.name, status: s.status, script: s.script, meta: s.meta,
    weight: s.id.includes('huibq') ? 100 : 50, enabled: true,
  }))
  health = createHealth({ file: healthFile })
  await health.load()
  resolver = createResolver({ health, sources })
}

function send(res, code, obj) {
  const body = JSON.stringify(obj)
  res.writeHead(code, { 'content-type': 'application/json; charset=utf-8', 'content-length': Buffer.byteLength(body) })
  res.end(body)
}

function authed(req) {
  const t = req.headers['x-luolin-token']
  return typeof t === 'string' && t.length === TOKEN.length && crypto.timingSafeEqual(Buffer.from(t), Buffer.from(TOKEN))
}

function readJson(req) {
  return new Promise((resolve, reject) => {
    let n = 0
    const chunks = []
    req.on('data', (c) => {
      n += c.length
      if (n > 1_000_000) { reject(new Error('body too large')); req.destroy(); return }
      chunks.push(c)
    })
    req.on('end', () => {
      if (!chunks.length) return resolve({})
      try { resolve(JSON.parse(Buffer.concat(chunks).toString('utf8'))) } catch (e) { reject(new Error('invalid json')) }
    })
    req.on('error', reject)
  })
}

function errCode(e) {
  const m = String(e && e.message ? e.message : e)
  if (/timeout/i.test(m)) return 'NET'
  if (/fetch failed|ENOTFOUND|EAI_AGAIN|socket/i.test(m)) return 'NET'
  if (/401|403/.test(m)) return 'AUTH'
  if (/429/.test(m)) return 'RATE'
  if (/5\d\d/.test(m)) return 'SRV'
  return 'GONE'
}

const routes = {
  'GET /health': async () => ({
    ok: true,
    name: 'luolin-sidecar',
    version: '0.0.1',
    uptimeMs: Date.now() - startedAt,
    sources: sources.map((s) => ({ id: s.id, name: s.name, status: s.status, version: s.meta ? s.meta.info.version : null })),
  }),
  'GET /sources': async () => ({ sources: sources.map((s) => ({ id: s.id, name: s.name, status: s.status, enabled: s.enabled })) }),
  'GET /health/sources': async () => ({ health: health.snapshot() }),
  'POST /lx/search': async (body) => {
    const searcher = SEARCHERS[body.source]
    if (!searcher) throw Object.assign(new Error('unsupported source: ' + body.source), { code: 'GONE' })
    const r = await searcher.search(String(body.keyword || ''), body.page || 1, body.limit || 20)
    return { source: body.source, total: r.total, list: r.list }
  },
  'POST /lx/url': async (body) => {
    if (!body.musicInfo) throw Object.assign(new Error('musicInfo required'), { code: 'GONE' })
    const out = await resolver.resolve({
      platform: body.platform || body.musicInfo.source,
      quality: body.quality || '128k',
      musicInfo: body.musicInfo,
      expectedDurationSec: body.expectedDurationSec || 0,
    })
    if (!out.ok) return { ok: false, tried: out.tried, totalMs: out.totalMs }
    return {
      ok: true, url: out.winner.url, provider: out.winner.source, quality: out.winner.quality,
      probe: out.winner.probe, ms: out.winner.ms, totalMs: out.totalMs,
    }
  },
}

const server = http.createServer(async (req, res) => {
  const key = req.method + ' ' + req.url.split('?')[0]
  try {
    if (key === 'GET /health' && !authed(req)) {
      // 健康检查允许无 token（仅暴露基本状态），其余必须鉴权
      const r = await routes['GET /health']()
      return send(res, 200, Object.assign(r, { authRequired: true }))
    }
    if (!authed(req)) return send(res, 401, { error: 'unauthorized' })
    const handler = routes[key]
    if (!handler) return send(res, 404, { error: 'not found: ' + key })
    const body = req.method === 'POST' ? await readJson(req) : {}
    const result = await handler(body)
    send(res, 200, result)
  } catch (e) {
    send(res, 500, { error: String(e.message || e).slice(0, 200), code: e.code || errCode(e) })
  }
})

await boot()
server.listen(PORT, HOST, () => {
  console.log('SIDECAR_READY ' + JSON.stringify({ host: HOST, port: PORT, token: TOKEN, sources: sources.length }))
})

process.on('SIGTERM', () => server.close(() => process.exit(0)))
