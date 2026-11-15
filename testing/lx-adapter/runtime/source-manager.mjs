// lx-adapter runtime: 内置源管理与缓存（首次拉取 → 落地 → 离线可用）
//
// 语义对齐上游：拉取一次性落地（UserApiOnlineImportModal.vue:64/79），之后从本地加载。
// 与上游不同点：我们显式维护「内置清单 + 镜像 + 校验结果」，供音源管理页展示。

import fs from 'node:fs/promises'
import path from 'node:path'
import { fetchScript, validateScript, cacheScript, loadCachedScript } from './loader.mjs'

export async function readManifest(manifestPath) {
  const raw = await fs.readFile(manifestPath, 'utf8')
  const data = JSON.parse(raw)
  if (!Array.isArray(data.sources)) throw new Error('清单格式错误：缺少 sources 数组')
  return data
}

export async function ensureSource(entry, { cacheDir, fetchImpl, offline = false } = {}) {
  const cached = await loadCachedScript(cacheDir, entry.id)
  if (cached) {
    try {
      const meta = validateScript(cached)
      return { id: entry.id, name: entry.name, status: 'cached', meta, script: cached }
    } catch (e) {
      // 缓存损坏 → 尝试重新拉取
      if (offline) return { id: entry.id, name: entry.name, status: 'cache-invalid', error: e.message }
    }
  }
  if (offline) return { id: entry.id, name: entry.name, status: 'missing', error: '离线且无缓存' }

  const urls = [entry.url, entry.mirror].filter(Boolean)
  let lastErr = null
  for (const u of urls) {
    try {
      const { text } = await fetchScript(u, { fetchImpl })
      const meta = validateScript(text)
      await cacheScript(cacheDir, entry.id, text)
      return { id: entry.id, name: entry.name, status: 'fetched', from: u, meta, script: text }
    } catch (e) {
      lastErr = e
    }
  }
  return { id: entry.id, name: entry.name, status: 'failed', error: lastErr ? lastErr.message : 'no url' }
}

export async function ensureAll(manifest, { cacheDir, fetchImpl, offline = false, concurrency = 2 } = {}) {
  const list = (manifest.sources || []).filter((s) => s.enabled !== false)
  const out = []
  for (let i = 0; i < list.length; i += concurrency) {
    const batch = list.slice(i, i + concurrency)
    const rs = await Promise.all(batch.map((e) => ensureSource(e, { cacheDir, fetchImpl, offline })))
    out.push(...rs)
  }
  return out
}
