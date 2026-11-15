// lx-adapter runtime: 源脚本的「在线链接 → 拉取 → 校验 → 缓存」
//
// 对齐上游（已 read）：
//   UserApiOnlineImportModal.vue:64  httpFetch(url, { follow_max: 3 })
//   UserApiOnlineImportModal.vue:72  脚本大小上限 9,000,000 字节
//   main/userApi/utils.ts:82 parseScriptInfo 必须以 /* ... */ 块注释开头，否则'无效的自定义源文件'
//   main/userApi/utils.ts:53 INFO_NAMES  name24/description36/author56/homepage1024/version36（超长截断）
//   main/userApi/utils.ts:90 脚本以 zlib deflate 压缩后落库
//   renderer/preload.js:325 lx.version='2.0.0'（宿主能力版本，供脚本自行判断）
//   ★ 上游没有 'apiVersion' 字段约定（此前本项目文档误记，已更正）

import fs from 'node:fs/promises'
import path from 'node:path'
import crypto from 'node:crypto'
import zlib from 'node:zlib'

export const MAX_SCRIPT_BYTES = 9_000_000
export const MAX_REDIRECTS = 3
export const INFO_LIMITS = { name: 24, description: 36, author: 56, homepage: 1024, version: 36 }

export async function fetchScript(url, { fetchImpl = globalThis.fetch, timeoutMs = 20000 } = {}) {
  if (!/^https?:\/\//.test(url)) throw new Error('仅支持 http(s) 链接')
  let current = url
  let res = null
  for (let i = 0; i <= MAX_REDIRECTS; i++) {
    res = await fetchImpl(current, { redirect: 'manual', signal: AbortSignal.timeout(timeoutMs) })
    const loc = res.headers.get('location')
    if (res.status >= 300 && res.status < 400 && loc) {
      current = new URL(loc, current).toString()
      continue
    }
    break
  }
  if (!res.ok) throw new Error('拉取失败: HTTP ' + res.status)
  const buf = Buffer.from(await res.arrayBuffer())
  if (buf.length > MAX_SCRIPT_BYTES) throw new Error('脚本过大（>9MB）')
  return { text: buf.toString('utf8'), bytes: buf.length, finalUrl: current }
}

function parseScriptInfo(script) {
  const head = /^\/\*[\S|\s]+?\*\//.exec(script)
  if (!head) throw new Error('无效的自定义源文件（缺少 /* ... */ 头部信息）')
  const infos = {}
  const rxp = /^\s?\*\s?@(\w+)\s(.+)$/
  for (const line of head[0].split(/\r?\n/)) {
    const m = rxp.exec(line)
    if (!m) continue
    const key = m[1]
    if (INFO_LIMITS[key] == null) continue
    infos[key] = m[2].trim()
  }
  for (const [key, len] of Object.entries(INFO_LIMITS)) {
    if (!infos[key]) infos[key] = ''
    else if (infos[key].length > len) infos[key] = infos[key].substring(0, len) + '...'
  }
  if (!infos.name) infos.name = 'user_api_' + new Date().toISOString()
  return infos
}

export function validateScript(text) {
  if (typeof text !== 'string' || !text.trim()) throw new Error('脚本为空')
  const info = parseScriptInfo(text)
  return {
    info,
    hash: crypto.createHash('sha256').update(text).digest('hex').slice(0, 16),
    bytes: Buffer.byteLength(text),
    hasRequestHandler: /\blx\s*\.\s*on\s*\(/.test(text),
  }
}

export function deflateScript(text) {
  return zlib.deflateSync(Buffer.from(text, 'utf8')).toString('base64')
}

export async function cacheScript(cacheDir, id, text) {
  await fs.mkdir(cacheDir, { recursive: true })
  const file = path.join(cacheDir, String(id).replace(/[^a-zA-Z0-9._-]/g, '_') + '.js')
  await fs.writeFile(file, text, 'utf8')
  return file
}

export async function loadCachedScript(cacheDir, id) {
  const file = path.join(cacheDir, String(id).replace(/[^a-zA-Z0-9._-]/g, '_') + '.js')
  try { return await fs.readFile(file, 'utf8') } catch { return null }
}
