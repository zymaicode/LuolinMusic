import { readFileSync } from 'node:fs'
const bufMod = await import('./assets/lin/lin-buffer.js'); bufMod.installBuffer()
const md5mod = await import('./assets/lin/lin-md5.js'); globalThis.__linMd5 = md5mod.default ?? md5mod
globalThis.__linSha = await import('./assets/lin/lin-sha.js')
const rt = await import('./assets/lin/lin-runtime.js'); globalThis.__linZlib = rt.default ?? rt
const aesMod = await import('data:text/javascript;base64,' + Buffer.from(readFileSync('./assets/lin/musicsdk-shim/aes.js','utf8')).toString('base64'))
globalThis.__linBlockCiphers = aesMod

// 打印完整响应（含 headers 与 body 长度）
const realFetch = globalThis.fetch
let n = 0
globalThis.fetch = async (url, opt) => {
  const res = await realFetch(url, opt)
  if (++n === 1) {
    const clone = res.clone()
    const buf = Buffer.from(await clone.arrayBuffer())
    console.log('status:', res.status)
    console.log('content-type:', res.headers.get('content-type'))
    console.log('content-length:', res.headers.get('content-length'))
    console.log('body bytes:', buf.length)
    console.log('body hex:', buf.subarray(0, 64).toString('hex'))
    console.log('body text:', buf.toString('utf8').slice(0, 300))
  }
  return res
}

globalThis.eval(readFileSync('./assets/lin/musicsdk.bundle.js', 'utf8'))
try { await globalThis.__linMusicSdk.search('wy', '晴天', 1, 1) } catch {}
