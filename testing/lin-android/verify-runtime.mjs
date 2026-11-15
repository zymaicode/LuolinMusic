// 在 Node 里验证纯 JS 版 lx.*（无设备，验证契约与 inflate 正确性）
import { createRequire } from 'node:module'
import zlib from 'node:zlib'
const require = createRequire(import.meta.url)
const rt = require('./assets/lin/lin-runtime.js')

let pass = 0, fail = 0
function check(name, cond, extra) {
  if (cond) { pass++; console.log('  PASS ' + name) }
  else { fail++; console.log('  FAIL ' + name + (extra ? ' :: ' + extra : '')) }
}

// --- 1) inflate 正确性（对比 Node zlib） ---
const payload = Buffer.from(JSON.stringify({ hello: '洛林音乐', arr: Array.from({ length: 200 }, (_, i) => i), nested: { a: 1 } }), 'utf8')
for (const [label, packed] of [['zlib', zlib.deflateSync(payload)], ['raw', zlib.deflateRawSync(payload)]]) {
  const out = label === 'zlib' ? rt.inflate(new Uint8Array(packed)) : rt.inflateRaw(new Uint8Array(packed))
  const got = Buffer.from(out).toString('utf8')
  check('inflate/' + label + ' 还原一致', got === payload.toString('utf8'), got.slice(0, 60))
}

// --- 2) base64 ---
const bytes = new Uint8Array([0, 1, 2, 250, 251, 252, 253, 254, 255])
check('b64 往返', Buffer.from(rt.b64decode(rt.b64encode(bytes))).equals(Buffer.from(bytes)))
check('b64 与 Node 一致', rt.b64encode(Buffer.from('洛林').toJSON().data ? new Uint8Array(Buffer.from('洛林')) : bytes) === Buffer.from('洛林').toString('base64'))

// --- 3) lx 契约：inited / on / dispatch / 校验 ---
globalThis.__linBridge = null
const h = rt.createLx({ scriptInfo: { name: 't' } })
h.lx.send('inited', { sources: { kg: { type: 'music', actions: ['musicUrl'], qualitys: ['128k', 'flac'] }, xx: { type: 'music', actions: ['musicUrl'], qualitys: ['128k'] } } })
  .then(async () => {
    const info = await h.waitInited()
    check('inited 过滤非法源', Object.keys(info.sources).join(',') === 'kg', JSON.stringify(info.sources))
    check('qualitys 白名单过滤', info.sources.kg.qualitys.join(',') === '128k,flac', info.sources.kg.qualitys.join(','))

    await h.lx.on('request', async ({ source, action, info: i }) => {
      if (action === 'musicUrl') return 'https://example.com/a.mp3'
      if (action === 'lyric') return { lyric: '[00:00.00]hi' }
      return 'nope'
    })
    const ok1 = await h.dispatch({ source: 'kg', action: 'musicUrl', info: { type: '128k' } })
    check('dispatch musicUrl', ok1.data.url === 'https://example.com/a.mp3')
    check('dispatch 带 type', ok1.data.type === '128k')

    const ok2 = await h.dispatch({ source: 'kg', action: 'lyric', info: {} })
    check('dispatch lyric', ok2.data.lyric === '[00:00.00]hi' && ok2.data.tlyric === null)

    // 负向：非法 URL
    const h2 = rt.createLx({ scriptInfo: {} })
    await h2.lx.send('inited', { sources: { kg: { type: 'music', actions: ['musicUrl'], qualitys: ['128k'] } } })
    await h2.lx.on('request', async () => 'not-a-url')
    try { await h2.dispatch({ source: 'kg', action: 'musicUrl', info: { type: '128k' } }); check('负向非法URL被拒', false) }
    catch (e) { check('负向非法URL被拒', e.message === 'failed', e.message) }

    // 负向：未注册 handler
    const h3 = rt.createLx({ scriptInfo: {} })
    try { await h3.dispatch({ source: 'kg', action: 'musicUrl', info: {} }); check('负向无handler被拒', false) }
    catch (e) { check('负向无handler被拒', /not defined/.test(e.message), e.message) }

    console.log('')
    console.log('RESULT: pass=' + pass + ' fail=' + fail)
    if (fail > 0) process.exitCode = 1
  })
  .catch((e) => { console.error('EXCEPTION', e); process.exitCode = 1 })
