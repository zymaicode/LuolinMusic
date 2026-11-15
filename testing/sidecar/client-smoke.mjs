// sidecar 冒烟：起服务 → 健康检查 → 搜索 → 取链 → 关闭
// 运行：node --import ../lx-adapter/register.mjs client-smoke.mjs
import { spawn } from 'node:child_process'
import { fileURLToPath } from 'node:url'

const here = fileURLToPath(new URL('.', import.meta.url))
const port = 17399
const token = 'test-token-' + Math.random().toString(16).slice(2)

const child = spawn(process.execPath, ['--import', '../lx-adapter/register.mjs', 'server.mjs'], {
  cwd: here,
  env: Object.assign({}, process.env, { LUOLIN_PORT: String(port), LUOLIN_TOKEN: token }),
  stdio: ['ignore', 'pipe', 'pipe'],
})

const ready = new Promise((resolve, reject) => {
  const to = setTimeout(() => reject(new Error('sidecar start timeout')), 20000)
  child.stdout.on('data', (d) => {
    const s = d.toString()
    if (s.includes('SIDECAR_READY')) { clearTimeout(to); resolve(s.trim()) }
  })
  child.stderr.on('data', (d) => process.stderr.write('[sidecar] ' + d.toString()))
})

const base = 'http://127.0.0.1:' + port
const H = { 'content-type': 'application/json', 'x-luolin-token': token }

try {
  console.log('boot: ' + (await ready))

  const h = await fetch(base + '/health').then((r) => r.json())
  console.log('health: ' + JSON.stringify(h))

  const unauth = await fetch(base + '/sources')
  console.log('auth check (no token): HTTP ' + unauth.status)

  const s = await fetch(base + '/lx/search', { method: 'POST', headers: H, body: JSON.stringify({ source: 'kw', keyword: '晴天 周杰伦', limit: 3 }) }).then((r) => r.json())
  console.log('search: total=' + s.total + ' first=' + (s.list && s.list[0] && s.list[0].name) + ' / ' + (s.list && s.list[0] && s.list[0].singer))

  const song = s.list[0]
  const musicInfo = { name: song.name, singer: song.singer, source: 'kw', songmid: song.songmid, interval: song.interval, albumName: song.albumName, img: '', typeUrl: {}, albumId: song.albumId, types: song.types, _types: song._types }
  function parseInterval(v) { const m = /^(\d+):(\d+)$/.exec(String(v || '').trim()); return m ? +m[1] * 60 + +m[2] : 0 }
  const expect = song._interval || parseInterval(song.interval)

  const u = await fetch(base + '/lx/url', { method: 'POST', headers: H, body: JSON.stringify({ platform: 'kw', quality: '128k', musicInfo, expectedDurationSec: expect }) }).then((r) => r.json())
  if (u.ok) {
    console.log('url: provider=' + u.provider + ' quality=' + u.quality + ' duration=' + Math.round(u.probe.durationSec) + 's bitrate=' + u.probe.bitrate + ' ms=' + u.ms)
    const head = await fetch(u.url, { headers: { Range: 'bytes=0-1023' } })
    console.log('url reachable: HTTP ' + head.status + ' content-type=' + head.headers.get('content-type'))
  } else {
    console.log('url FAILED: ' + JSON.stringify(u.tried))
  }

  const hh = await fetch(base + '/health/sources', { headers: H }).then((r) => r.json())
  console.log('health snapshot: ' + hh.health.map((x) => x.provider + '|' + x.platform + ' ok=' + x.ok + ' fail=' + x.fail + ' ' + x.circuit).join(' ; '))
} finally {
  child.kill()
}
