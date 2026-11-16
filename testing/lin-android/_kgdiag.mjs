import { readFileSync } from 'node:fs'
import vm from 'node:vm'

const sandbox = {
  console, setTimeout, clearTimeout, setInterval, clearInterval,
  TextEncoder, TextDecoder, Promise, Math, Date, JSON, Array, Object, String, Number, Error,
  Uint8Array, Uint32Array, URL, URLSearchParams,
  navigator: { userAgent: 'node' }, AbortController, AbortSignal,
  atob: (s) => Buffer.from(s, 'base64').toString('binary'),
  btoa: (s) => Buffer.from(s, 'binary').toString('base64'),
}
sandbox.window = sandbox; sandbox.globalThis = sandbox; sandbox.self = sandbox
sandbox.fetch = async (url, init) => fetch(url, { method: init && init.method, headers: init && init.headers })

vm.createContext(sandbox)
const load = (f) => vm.runInContext(readFileSync(f, 'utf8'), sandbox, { filename: f })
load('./assets/lin/lin-buffer.js'); sandbox.window.LinBuffer.installBuffer({ force: true })
load('./assets/lin/lin-md5.js'); load('./assets/lin/lin-sha.js')
load('./assets/lin/musicsdk-shim/aes.js'); load('./assets/lin/lin-runtime.js')
sandbox.__linMd5 = sandbox.__linMd5 || sandbox.linMd5
sandbox.__linSha = sandbox.linSha
sandbox.__linZlib = sandbox.__linRuntime
load('./assets/lin/musicsdk.bundle.js')

const ms = sandbox.__linMusicSdk.sources.kg.musicSearch
const a = await ms.musicSearch('晴天', 1, 2)
console.log('type:', typeof a, '| keys:', a && typeof a === 'object' ? Object.keys(a).join(',') : '-')
if (a && typeof a === 'object') {
  console.log('error_code:', a.error_code, '| hasData:', !!a.data, '| listsLen:', a.data && a.data.lists ? a.data.lists.length : -1)
}
// 完整 search
try {
  const b = await ms.search('晴天', 1, 2)
  console.log('search OK: len=' + (b.list ? b.list.length : -1) + ' total=' + b.total)
  if (b.list && b.list[0]) console.log('first:', b.list[0].name, '-', b.list[0].singer, '| hash:', b.list[0].hash)
} catch (e) { console.log('search FAIL:', e.message.slice(0, 60)) }
