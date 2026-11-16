// 全平台搜索验证（script 标签加载顺序，模拟 WebView）
import { readFileSync } from 'node:fs'
import vm from 'node:vm'

const sandbox = {
  console, setTimeout, clearTimeout, setInterval, clearInterval,
  TextEncoder, TextDecoder, Promise, Math, Date, JSON, Array, Object, String, Number, Error,
  Uint8Array, Uint32Array, URL, URLSearchParams,
  navigator: { userAgent: 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/104 Mobile Safari/537.36' },
  location: { href: 'file:///android_asset/lin/runtime.html' },
  document: { createElement: () => ({ style: {} }) },
  AbortController, AbortSignal, atob: (s) => Buffer.from(s, 'base64').toString('binary'),
  btoa: (s) => Buffer.from(s, 'binary').toString('base64'),
}
sandbox.window = sandbox; sandbox.globalThis = sandbox; sandbox.self = sandbox
sandbox.fetch = async (url, init) => fetch(url, { method: init && init.method, headers: init && init.headers, body: init && init.body })

vm.createContext(sandbox)
const load = (f) => vm.runInContext(readFileSync(f, 'utf8'), sandbox, { filename: f })

// 严格按 runtime.html 的顺序
load('./assets/lin/lin-buffer.js')
load('./assets/lin/lin-md5.js')
load('./assets/lin/lin-sha.js')
load('./assets/lin/musicsdk-shim/aes.js')
load('./assets/lin/lin-runtime.js')
load('./assets/lin/musicsdk.bundle.js')

sandbox.__linMd5 = sandbox.__linMd5 || sandbox.linMd5
sandbox.__linSha = sandbox.linSha
sandbox.__linZlib = sandbox.__linRuntime

let pass = 0, fail = 0
const check = (n, c, x) => { if (c) { pass++; console.log('  PASS ' + n) } else { fail++; console.log('  FAIL ' + n + ' :: ' + (x||'')) } }

check('Buffer 注入', typeof sandbox.__linBufFrom === 'function')
check('bundle 加载', !!sandbox.__linMusicSdk)

const sdk = sandbox.__linMusicSdk
for (const p of ['kg', 'kw', 'tx', 'wy', 'mg']) {
  const t0 = Date.now()
  try {
    const r = await sdk.search(p, '晴天', 1, 2)
    const n = (r.list || []).length
    const f = (r.list || [])[0] || {}
    if (n > 0) { pass++; console.log('  PASS ' + p.padEnd(3) + ' 搜索 ' + String(Date.now()-t0).padStart(5) + 'ms n=' + n + '  ' + (f.name||'?') + ' - ' + (f.singer||'?')) }
    else { fail++; console.log('  FAIL ' + p.padEnd(3) + ' 搜索 空结果') }
  } catch (e) {
    fail++
    console.log('  FAIL ' + p.padEnd(3) + ' 搜索 ' + String(Date.now()-t0).padStart(5) + 'ms ' + String(e.message).slice(0,70))
  }
}
console.log('')
console.log('RESULT: pass=' + pass + ' fail=' + fail)
if (fail > 0) process.exitCode = 1
