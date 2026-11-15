// 验证纯 JS MD5 与 Node crypto 逐字符一致（含中文、长文本、边界长度）
import { createRequire } from 'node:module'
import crypto from 'node:crypto'
const require = createRequire(import.meta.url)
const { md5 } = require('./assets/lin/lin-md5.js')

let pass = 0, fail = 0
function check(name, cond, extra) {
  if (cond) { pass++; console.log('  PASS ' + name) }
  else { fail++; console.log('  FAIL ' + name + ' :: ' + (extra || '')) }
}

const cases = [
  '',
  'a',
  'abc',
  'message digest',
  'abcdefghijklmnopqrstuvwxyz',
  'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789',
  '12345678901234567890123456789012345678901234567890123456789012345678901234567890',
  '洛林音乐',
  '晴天 周杰伦',
  'a'.repeat(55),   // padding 边界：刚好 <= 56
  'a'.repeat(56),   // padding 边界：需要额外块
  'a'.repeat(63),
  'a'.repeat(64),
  'a'.repeat(65),
  'a'.repeat(1000),
  'x'.repeat(100000),
]

for (const s of cases) {
  const expected = crypto.createHash('md5').update(s, 'utf8').digest('hex')
  const actual = md5(s)
  const label = s.length > 20 ? ('len=' + s.length) : JSON.stringify(s)
  check('md5(' + label + ')', expected === actual, 'expected=' + expected + ' actual=' + actual)
}

// 签名场景模拟（源脚本常见用法）
const params = 'appid=1005&clientver=11451&keyword=' + encodeURIComponent('晴天')
const salt = 'OIlwieks28dk2k092lksi2UIkp'
check('签名拼接', md5(salt + params + salt) === crypto.createHash('md5').update(salt + params + salt, 'utf8').digest('hex'))

console.log('')
console.log('RESULT: pass=' + pass + ' fail=' + fail)
if (fail > 0) process.exitCode = 1
