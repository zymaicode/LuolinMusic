// 验证纯 JS SHA-1 / SHA-256 与 node:crypto 一致（含标准向量）
import crypto from 'node:crypto'
import { sha1, sha256 } from './assets/lin/lin-sha.js'

let pass = 0, fail = 0
const check = (n, c, x) => { if (c) { pass++; console.log('  PASS ' + n) } else { fail++; console.log('  FAIL ' + n + ' :: ' + (x||'')) } }

const cases = ['', 'a', 'abc', 'message digest', '洛林音乐', 'a'.repeat(55), 'a'.repeat(56), 'a'.repeat(63), 'a'.repeat(64), 'a'.repeat(1000), 'x'.repeat(100000)]
for (const s of cases) {
  const label = s.length > 20 ? 'len=' + s.length : JSON.stringify(s)
  check('sha1 ' + label, sha1(s) === crypto.createHash('sha1').update(s, 'utf8').digest('hex'))
  check('sha256 ' + label, sha256(s) === crypto.createHash('sha256').update(s, 'utf8').digest('hex'))
}

// 标准测试向量
check('sha1("abc") 标准向量', sha1('abc') === 'a9993e364706816aba3e25717850c26c9cd0d89d', sha1('abc'))
check('sha256("abc") 标准向量', sha256('abc') === 'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad', sha256('abc'))
check('sha256("") 标准向量', sha256('') === 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855', sha256(''))

console.log('')
console.log('RESULT: pass=' + pass + ' fail=' + fail)
if (fail > 0) process.exitCode = 1
