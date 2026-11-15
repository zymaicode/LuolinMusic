// 内置源管理验证：冷启动拉取 → 热启动走缓存 → 离线可用
// 运行：node --import ./register.mjs smoke-manager.mjs

import fs from 'node:fs/promises'
import { fileURLToPath } from 'node:url'
import { readManifest, ensureAll } from './runtime/source-manager.mjs'

const manifestPath = fileURLToPath(new URL('./config/builtin-sources.json', import.meta.url))
const cacheDir = fileURLToPath(new URL('./.cache/sources', import.meta.url))

const manifest = await readManifest(manifestPath)
console.log('manifest: ' + manifest.sources.length + ' 个内置源')

// 1) 冷启动：清空缓存后在线拉取
await fs.rm(cacheDir, { recursive: true, force: true })
const cold = await ensureAll(manifest, { cacheDir, concurrency: 2 })
console.log('--- 冷启动 ---')
for (const r of cold) console.log('  ' + r.id + ' | ' + r.status + ' | ' + (r.meta ? (r.meta.info.name + ' v' + r.meta.info.version) : (r.error || '')))

// 2) 热启动：缓存命中，且禁用网络（fetch 直接抛错）证明不依赖网络
const offlineFetch = () => { throw new Error('network disabled in this run') }
const warm = await ensureAll(manifest, { cacheDir, fetchImpl: offlineFetch, concurrency: 2 })
console.log('--- 热启动（网络禁用） ---')
for (const r of warm) console.log('  ' + r.id + ' | ' + r.status + ' | ' + (r.meta ? (r.meta.info.name + ' v' + r.meta.info.version) : (r.error || '')))

// 3) 离线且无缓存：应报 missing 而非崩溃
await fs.rm(cacheDir, { recursive: true, force: true })
const offline = await ensureAll(manifest, { cacheDir, offline: true })
console.log('--- 离线且无缓存 ---')
for (const r of offline) console.log('  ' + r.id + ' | ' + r.status + ' | ' + (r.error || ''))

// 4) 恢复缓存供后续使用
await ensureAll(manifest, { cacheDir, concurrency: 2 })
console.log('--- 已恢复缓存 ---')