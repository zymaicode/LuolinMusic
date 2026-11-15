// 冒烟测试：lx.* 注入面 + 沙箱 + 派发 + 返回值校验
// 运行：node --import ./register.mjs smoke-userapi.mjs

import fs from 'node:fs/promises'
import { runSourceScript } from './runtime/host.mjs'
import { validateScript } from './runtime/loader.mjs'

const scriptText = await fs.readFile(new URL('./fixtures/fixture-source.js', import.meta.url), 'utf8')

const meta = validateScript(scriptText)
console.log('validate:', JSON.stringify(meta))

const host = runSourceScript(scriptText, { scriptInfo: { name: 'fixture', version: '1.0.0' } })
const apiInfo = await host.waitInited()
console.log('inited:', JSON.stringify(apiInfo))

const t0 = Date.now()
const res = await host.dispatch({ source: 'kg', action: 'musicUrl', info: { name: '晴天', singer: '周杰伦', type: '128k' } })
console.log('dispatchMs=' + (Date.now() - t0), JSON.stringify(res))

// 负向用例 1：返回值不合法应被拒
const bad = runSourceScript(
  "lx.send('inited',{sources:{kg:{type:'music',actions:['musicUrl'],qualitys:['128k']}}});lx.on('request',async()=>'not-a-url')",
  { scriptInfo: { name: 'bad' } }
)
await bad.waitInited()
try {
  await bad.dispatch({ source: 'kg', action: 'musicUrl', info: { type: '128k' } })
  console.log('NEGATIVE-1 FAILED: 非法 URL 未被拒绝')
} catch (e) {
  console.log('NEGATIVE-1 OK: ' + e.message)
}

// 负向用例 2：未注册 lx.on 的脚本应被 dispatch 拒绝
const none = runSourceScript("lx.send('inited',{sources:{}})", { scriptInfo: { name: 'none' } })
await none.waitInited().catch(() => null)
try {
  await none.dispatch({ source: 'kg', action: 'musicUrl', info: {} })
  console.log('NEGATIVE-2 FAILED: 无 handler 仍被放行')
} catch (e) {
  console.log('NEGATIVE-2 OK: ' + e.message)
}

// 负向用例 3：非音源脚本应被 validateScript 拒绝
try {
  validateScript('console.log(1)')
  console.log('NEGATIVE-3 FAILED: 非音源脚本未被拒绝')
} catch (e) {
  console.log('NEGATIVE-3 OK: ' + e.message)
}
