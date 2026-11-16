// 全平台搜索（模拟浏览器加载顺序：script 标签方式）
import { readFileSync } from 'node:fs'
import nc from 'node:crypto'
import vm from 'node:vm'

// 构造一个近似浏览器的全局环境
const sandbox = {
  console, setTimeout, clearTimeout, setInterval, clearInterval,
  TextEncoder, TextDecoder, Promise, Math, Date, JSON, Array, Object, String, Number, Error, Uint8Array, Uint32Array, Int32Array,
  crypto: nc.webcrypto,
  fetch: (...args) => globalThis.fetch(...args),
  URL, URLSearchParams,
  // WebView 里天然存在；沙箱需要补（infSign.min.js 依赖）
  navigator: { userAgent: 'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 Chrome/120 Mobile Safari/537.36' },
  location: { href: 'file:///android_asset/lin/runtime.html', protocol: 'file:' },
  document: { createElement: () => ({ style: {} }) },
  // WebView 原生支持；Node 沙箱需补
  AbortController, AbortSignal, Headers, Request, Response, Blob, FormData, atob, btoa,
}
sandbox.window = sandbox
sandbox.globalThis = sandbox
sandbox.self = sandbox
vm.createContext(sandbox)

function loadScript(path) {
  const code = readFileSync(path, 'utf8')
  vm.runInContext(code, sandbox, { filename: path })
}

// 严格按 runtime.html 的顺序
loadScript('./assets/lin/lin-buffer.js')
// Buffer 必须在 bundle 之前挂到全局（bundle 顶层就用到 Buffer.from）
sandbox.window.LinBuffer.installBuffer({ force: true })
loadScript('./assets/lin/lin-md5.js')
loadScript('./assets/lin/lin-sha.js')
loadScript('./assets/lin/musicsdk-shim/aes.js')
loadScript('./assets/lin/lin-runtime.js')
loadScript('./assets/lin/musicsdk.bundle.js')

let pass = 0, fail = 0
const check = (n, c, x) => { if (c) { pass++; console.log('  PASS ' + n) } else { fail++; console.log('  FAIL ' + n + ' :: ' + (x||'')) } }

// 依赖是否齐全
sandbox.window.LinBuffer && sandbox.window.LinBuffer.installBuffer()
check('Buffer 注入', typeof sandbox.__linBufFrom === 'function')
check('MD5 可用', !!(sandbox.__linMd5 && sandbox.__linMd5.md5))
check('SHA 可用', !!(sandbox.linSha && sandbox.linSha.sha1))
check('zlib 可用', !!(sandbox.__linRuntime && sandbox.__linRuntime.inflate))
check('AES 可用', !!sandbox.__linBlockCiphers)
check('bundle 可用', !!sandbox.__linMusicSdk)

// 把 shim 需要的全局补齐（bundle 内部引用）
sandbox.__linMd5 = sandbox.__linMd5 || sandbox.linMd5
sandbox.__linSha = sandbox.linSha
sandbox.__linZlib = sandbox.__linRuntime

// 真实搜索（在沙箱里执行）
const sdk = sandbox.__linMusicSdk
if (sdk) {
  for (const p of ['kg','kw','tx','wy','mg']) {
    const t0 = Date.now()
    try {
      const r = await sdk.search(p, '晴天', 1, 2)
      const n = (r.list || []).length
      const f = (r.list || [])[0] || {}
      if (n > 0) { pass++; console.log('  PASS ' + p.padEnd(3) + ' 搜索 ' + String(Date.now()-t0).padStart(5) + 'ms n=' + n + '  ' + (f.name||'?') + ' - ' + (f.singer||'?')) }
      else { fail++; console.log('  FAIL ' + p.padEnd(3) + ' 搜索 空结果') }
    } catch (e) {
      fail++
      console.log('  FAIL ' + p.padEnd(3) + ' 搜索 ' + String(Date.now()-t0).padStart(5) + 'ms ' + String(e.message).slice(0,80))
    }
  }
}

console.log('')
console.log('RESULT: pass=' + pass + ' fail=' + fail)
if (fail > 0) process.exitCode = 1