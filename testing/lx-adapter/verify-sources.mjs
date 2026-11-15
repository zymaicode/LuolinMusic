// 批量验证社区音源：拉取 → 校验头部 → 沙箱加载 → 打印声明能力
// 运行：node --import ./register.mjs verify-sources.mjs
// 注意：第三方脚本内部可能有异步更新检查，失败不应中断整轮验证 → 全局兜底。

import { fetchScript, validateScript } from './runtime/loader.mjs'
import { runSourceScript } from './runtime/host.mjs'

process.on('unhandledRejection', (e) => {
  console.log('[warn] unhandledRejection: ' + (e && e.message ? e.message : String(e)).slice(0, 120))
})
process.on('uncaughtException', (e) => {
  console.log('[warn] uncaughtException: ' + (e && e.message ? e.message : String(e)).slice(0, 120))
})

const BASE = 'https://raw.githubusercontent.com/pdone/lx-music-source/main'
const NAMES = process.argv.slice(2).length ? process.argv.slice(2) : ['changqing', 'huibq', 'ikun', 'lx', 'sixyin', 'juhe']

const rows = []
for (const name of NAMES) {
  const url = BASE + '/' + name + '/latest.js'
  const t0 = Date.now()
  let text, bytes, meta, host, info
  try {
    const fetched = await fetchScript(url, { timeoutMs: 25000 })
    text = fetched.text
    bytes = fetched.bytes
    meta = validateScript(text)
  } catch (e) {
    rows.push([name, 'FETCH-FAIL', '-', '-', String(e.message).slice(0, 70), '-', Date.now() - t0])
    continue
  }
  try {
    host = runSourceScript(text, { scriptInfo: meta.info })
    info = await Promise.race([
      host.waitInited(),
      new Promise((_, rej) => setTimeout(() => rej(new Error('init timeout 4s')), 4000)),
    ])
    const sources = Object.keys(info.sources || {})
    const detail = sources.map((s) => s + ':' + ((info.sources[s].actions) || []).join('/')).join(' ')
    rows.push([name, 'LOAD-OK', bytes, meta.info.version || '-', meta.info.name.slice(0, 18), detail, Date.now() - t0])
  } catch (e) {
    rows.push([name, 'LOAD-FAIL', bytes, meta.info.version || '-', String(e.message).slice(0, 70), '-', Date.now() - t0])
  }
}

console.log('')
console.log('name | status | bytes | ver | title | capabilities | ms')
for (const r of rows) console.log(r.join(' | '))
