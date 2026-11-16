// 验证纯 JS AES-ECB 与 node:crypto 逐字节一致
import crypto from 'node:crypto'
import { readFileSync } from 'node:fs'

const src = readFileSync('./assets/lin/musicsdk-shim/aes.js', 'utf8')
const mod = await import('data:text/javascript;base64,' + Buffer.from(src).toString('base64'))
const { aesEcbEncrypt, aesEcbDecrypt } = mod

let pass = 0, fail = 0
const check = (n, c, x) => { if (c) { pass++; console.log('  PASS ' + n) } else { fail++; console.log('  FAIL ' + n + ' :: ' + (x||'')) } }

// node 侧封装：必须 update + final 才完整
function nodeEnc(key, buf) {
  const c = crypto.createCipheriv('aes-' + key.length * 8 + '-ecb', key, null)
  c.setAutoPadding(false)
  return Buffer.concat([c.update(buf), c.final()])
}
function nodeDec(key, buf) {
  const d = crypto.createDecipheriv('aes-' + key.length * 8 + '-ecb', key, null)
  d.setAutoPadding(false)
  return Buffer.concat([d.update(buf), d.final()])
}

for (const klen of [16, 24, 32]) {
  for (const len of [16, 64, 1024]) {
    const key = crypto.randomBytes(klen)
    const plain = crypto.randomBytes(len)
    const exp = nodeEnc(key, plain)
    const act = aesEcbEncrypt(new Uint8Array(plain), new Uint8Array(key))
    check('AES-' + klen*8 + ' len=' + len + ' 加密一致', Buffer.from(act).equals(exp))

    const dec = aesEcbDecrypt(new Uint8Array(exp), new Uint8Array(key))
    check('AES-' + klen*8 + ' len=' + len + ' 解密一致', Buffer.from(dec).equals(plain))
    check('AES-' + klen*8 + ' len=' + len + ' 与 node 解密一致', Buffer.from(dec).equals(nodeDec(key, exp)))
  }
}

// FIPS-197 附录 C.1 标准向量
const k = Uint8Array.from([0x00,0x01,0x02,0x03,0x04,0x05,0x06,0x07,0x08,0x09,0x0a,0x0b,0x0c,0x0d,0x0e,0x0f])
const pt = Uint8Array.from([0x00,0x11,0x22,0x33,0x44,0x55,0x66,0x77,0x88,0x99,0xaa,0xbb,0xcc,0xdd,0xee,0xff])
const want = '69c4e0d86a7b0430d8cdb78070b4c55a'
const got = Buffer.from(aesEcbEncrypt(pt, k)).toString('hex')
check('FIPS-197 C.1 加密向量', got === want, 'got=' + got)
const back = Buffer.from(aesEcbDecrypt(Uint8Array.from(Buffer.from(want,'hex')), k)).toString('hex')
check('FIPS-197 C.1 解密向量', back === '00112233445566778899aabbccddeeff', 'got=' + back)

// FIPS-197 附录 C.3（AES-256）
const k256 = Uint8Array.from(Array.from({length:32},(_,i)=>i))
const want256 = '8ea2b7ca516745bfeafc49904b496089'
const got256 = Buffer.from(aesEcbEncrypt(pt, k256)).toString('hex')
check('FIPS-197 C.3 加密向量', got256 === want256, 'got=' + got256)

console.log('')
console.log('RESULT: pass=' + pass + ' fail=' + fail)
if (fail > 0) process.exitCode = 1