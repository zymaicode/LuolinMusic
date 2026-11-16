// PKCS#7 填充 + 全平台搜索
import nc from 'node:crypto'
import { readFileSync } from 'node:fs'

const bufMod = await import('./assets/lin/lin-buffer.js'); bufMod.installBuffer()
const md5mod = await import('./assets/lin/lin-md5.js'); globalThis.__linMd5 = md5mod.default ?? md5mod
globalThis.__linSha = await import('./assets/lin/lin-sha.js')
const rt = await import('./assets/lin/lin-runtime.js'); globalThis.__linZlib = rt.default ?? rt
const aesMod = await import('data:text/javascript;base64,' + Buffer.from(readFileSync('./assets/lin/musicsdk-shim/aes.js','utf8')).toString('base64'))
globalThis.__linBlockCiphers = aesMod
const cryptoShim = await import('data:text/javascript;base64,' + Buffer.from(readFileSync('./assets/lin/musicsdk-shim/crypto.js','utf8')).toString('base64'))

let pass = 0, fail = 0
const check = (n, c, x) => { if (c) { pass++; console.log('  PASS ' + n) } else { fail++; console.log('  FAIL ' + n + ' :: ' + (x||'')) } }

// --- 1) PKCS#7 默认填充：任意长度都必须与 node 一致 ---
for (const len of [0, 1, 15, 16, 17, 31, 100]) {
  const key = nc.randomBytes(16)
  const plain = nc.randomBytes(len)
  const ncC = nc.createCipheriv('aes-128-ecb', key, null) // 默认 autoPadding=true
  const exp = Buffer.concat([ncC.update(plain), ncC.final()])

  const sh = cryptoShim.createCipheriv('aes-128-ecb', key, null)
  sh.update(Buffer.from(plain))
  const act = Buffer.from(sh.final())
  check('PKCS7 填充 len=' + len, act.equals(exp), 'act=' + act.length + ' exp=' + exp.length)
}

// --- 2) 解填充往返 ---
for (const len of [1, 16, 100]) {
  const key = nc.randomBytes(16)
  const plain = nc.randomBytes(len)
  const ncC = nc.createCipheriv('aes-128-ecb', key, null)
  const ct = Buffer.concat([ncC.update(plain), ncC.final()])
  const shD = cryptoShim.createDecipheriv('aes-128-ecb', key, null)
  shD.update(ct)
  const back = Buffer.from(shD.final())
  check('解填充往返 len=' + len, back.equals(plain), 'got=' + back.length)
}

// --- 3) 全平台搜索 ---
globalThis.eval(readFileSync('./assets/lin/musicsdk.bundle.js', 'utf8'))
const sdk = globalThis.__linMusicSdk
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

console.log('')
console.log('RESULT: pass=' + pass + ' fail=' + fail)
if (fail > 0) process.exitCode = 1
