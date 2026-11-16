// 验证浏览器版 zlib shim：deflateRaw 必须生成 node:zlib 能解压的合法流
import zlib from 'node:zlib'
import crypto from 'node:crypto'

let pass = 0, fail = 0
const check = (n, c, x) => { if (c) { pass++; console.log('  PASS ' + n) } else { fail++; console.log('  FAIL ' + n + ' :: ' + (x||'')) } }

// --- 纯 JS stored-block deflateRaw ---
function deflateRawStored(src) {
  const MAX = 0xffff
  const chunks = []
  let off = 0
  do {
    const len = Math.min(MAX, src.length - off)
    const last = off + len >= src.length ? 1 : 0
    chunks.push(last)
    const l = len, n = ~len & 0xffff
    chunks.push(l & 0xff, (l >> 8) & 0xff, n & 0xff, (n >> 8) & 0xff)
    for (let i = 0; i < len; i++) chunks.push(src[off + i])
    off += len
  } while (off < src.length)
  return new Uint8Array(chunks)
}

// RFC1951: BFINAL(1bit) + BTYPE(2bit) = 0b001 → 字节值 0x01
const cases = [
  new Uint8Array(0),
  new Uint8Array([0x41]),
  new TextEncoder().encode('hello world'),
  new TextEncoder().encode(JSON.stringify({ a: 1, b: '洛林' })),
  crypto.randomBytes(65535),
  crypto.randomBytes(65536),
  crypto.randomBytes(150000),
]

for (const c of cases) {
  const packed = deflateRawStored(c)
  let out
  try { out = zlib.inflateRawSync(Buffer.from(packed)) }
  catch (e) { check('len=' + c.length + ' 可解压', false, e.message); continue }
  check('deflateRaw len=' + c.length + ' 往返一致', Buffer.from(out).equals(Buffer.from(c)))
}

// 头部字节验证：BFINAL+BTYPE 应为 0x01（最后一块）或 0x00
const small = deflateRawStored(new TextEncoder().encode('abc'))
check('首字节为合法块头', (small[0] & 0x07) === 0x01 || (small[0] & 0x07) === 0x00, '0x' + small[0].toString(16))

console.log('')
console.log('RESULT: pass=' + pass + ' fail=' + fail)
if (fail > 0) process.exitCode = 1