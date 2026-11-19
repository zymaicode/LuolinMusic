// 批量实测社区音源（T-新）：抓取 → 加载 → search → musicUrl → URL探测
// 运行：node --import ./register.mjs batch-probe-sources.mjs
import { fileURLToPath } from 'node:url'
import { fetchScript, validateScript, cacheScript } from './runtime/loader.mjs'
import { runSourceScript } from './runtime/host.mjs'
import kgSearch from './vendor/lx-kernel-desktop/utils/musicSdk/kg/musicSearch.js'

process.on('unhandledRejection', (e) => {})
process.on('uncaughtException', (e) => {})

const URLS = [
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/sixyin/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/lx/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/changqing/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/huibq/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/flower/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/fish/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/grass/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/huanyin/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/xinghai/latest.js',
  'https://raw.githubusercontent.com/pdone/lx-music-source/main/feichangdao/latest.js',
  'https://fastly.jsdelivr.net/gh/ayuday/lxmusic-source/sixyin1.2.1.js',
  'https://fastly.jsdelivr.net/gh/ayuday/lxmusic-source/huibq.js',
  'https://fastly.jsdelivr.net/gh/ayuday/lxmusic-source/ikun_latest.js',
  'https://fastly.jsdelivr.net/gh/ayuday/lxmusic-source/monster.js',
  'https://fastly.jsdelivr.net/gh/ayuday/lxmusic-source/zhizun.js',
]

const cacheDir = fileURLToPath(new URL('./.cache/sources', import.meta.url))
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

function idOf(url) {
  const pm = url.match(/\/main\/([^/]+)\//);
  if (pm) return 'pdone_' + pm[1];
  const m = url.match(/\/([^/]+)\.js$/);
  return 'ayu_' + (m ? m[1] : 'x').replace(/[^a-zA-Z0-9._-]/g, '_')
}

async function probeUrl(url) {
  try {
    const ctl = new AbortController(); const t = setTimeout(() => ctl.abort(), 6000)
    const r = await fetch(url, { headers: { Range: 'bytes=0-1023' }, signal: ctl.signal })
    clearTimeout(t)
    const ok = (r.status === 200 || r.status === 206) && /audio|video|octet-stream/i.test(r.headers.get('content-type') || '')
    await r.arrayBuffer?.().catch(()=>{})
    return ok
  } catch { return false }
}

const rows = []
let song = null
try { const res = await kgSearch.search('晴天 周杰伦', 1, 5); song = res.list.find((s) => s._types && s._types['128k']) || res.list[0] } catch {}
if (!song) { console.log('KG搜索失败，无法取样本'); process.exit(1) }
const songInfo = { name: song.name, singer: song.singer, hash: song.hash, songmid: song.songmid, source: 'kg', types: song.types, _types: song._types }
console.log('样本: ' + song.name + ' hash=' + song.hash)

for (const url of URLS) {
  const id = idOf(url)
  const t0 = Date.now()
  const row = { id, fetch: '-', init: '-', caps: '-', url: '-', probe: '-', note: '' }
  try {
    const f = await fetchScript(url, { timeoutMs: 25000 })
    const meta = validateScript(f.text)
    await cacheScript(cacheDir, id, f.text)
    row.fetch = f.bytes + 'B'
    row.caps = meta.info.name ? meta.info.name.slice(0,16) : '-'
    const host = runSourceScript(f.text, { scriptInfo: meta.info })
    const api = await Promise.race([host.waitInited(), new Promise((_, rj) => setTimeout(() => rj(new Error('init4s')), 4000))])
    const kg = api.sources && api.sources.kg
    if (!kg || !kg.actions || !kg.actions.includes('musicUrl')) { row.init='NO_KG_URL'; rows.push(row); continue }
    row.init = 'OK'
    row.caps = (kg.qualitys || []).slice(0,4).join(',')
    const q = (kg.qualitys || []).includes('128k') ? '128k' : (kg.qualitys || [])[0]
    // [按落雪契约] dispatch 返回 {source,action,data:{type,url}}；info 用 App 格式 {type, musicInfo}
    const r = await Promise.race([
      host.dispatch({ source: 'kg', action: 'musicUrl', info: { type: q, musicInfo: songInfo } }),
      new Promise((_, rj) => setTimeout(() => rj(new Error('url8s')), 8000))
    ])
    let u = null
    if (typeof r === 'string' && /^https?:\/\//.test(r)) u = r
    else if (r && r.data && typeof r.data.url === 'string' && /^https?:\/\//.test(r.data.url)) u = r.data.url
    else if (r && typeof r === 'object') {
      for (const k of ['url','data','musicUrl','link','src']) {
        const v = r[k]; if (typeof v === 'string' && /^https?:\/\//.test(v)) { u = v; break }
      }
    }
    if (!u) { row.url = 'NO_URL(' + (typeof r) + '):' + JSON.stringify(r).slice(0,30); rows.push(row); continue }
    row.url = String(u).slice(0, 45)
    row.probe = (await probeUrl(String(u))) ? 'PASS' : 'FAIL'
  } catch (e) {
    row.note = String(e.message || e).slice(0, 45)
  }
  rows.push(row)
  await sleep(300)
}

console.log('')
console.log('id | fetch | init | caps | url | probe | note')
for (const r of rows) console.log([r.id, r.fetch, r.init, r.caps, r.url, r.probe, r.note].join(' | '))