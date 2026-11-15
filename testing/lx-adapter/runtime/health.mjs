// 源健康度与熔断（按 provider × platform 二维）
// 对应 TRD §27.2 / §7.2：健康度决定「该不该探」，熔断决定「现在能不能探」

import fs from 'node:fs/promises'
import path from 'node:path'

export const FAIL_KINDS = ['NET', 'AUTH', 'RISK', 'RATE', 'SRV', 'GONE', 'RIGHT']

const DEFAULTS = { openAfter: 3, cooldownMs: 5 * 60 * 1000, halfOpenMax: 1 }

export function createHealth({ file, now = () => Date.now(), opts = {} } = {}) {
  const cfg = Object.assign({}, DEFAULTS, opts)
  const map = new Map() // key = provider|platform
  const key = (p, pf) => p + '|' + pf

  const get = (p, pf) => map.get(key(p, pf)) || {
    provider: p, platform: pf,
    ok: 0, fail: 0, consecutiveFail: 0,
    kinds: {}, circuit: 'closed', openedAt: 0, lastOkAt: 0, lastFailAt: 0,
  }

  const set = (p, pf, v) => map.set(key(p, pf), v)

  // 熔断状态判定（含半开）
  function state(provider, platform, t = now()) {
    const h = get(provider, platform)
    if (h.circuit === 'open' && t - h.openedAt >= cfg.cooldownMs) {
      h.circuit = 'half-open'
      h.halfOpenUsed = 0
      set(provider, platform, h)
    }
    return h
  }

  function shouldAttempt(provider, platform, t = now()) {
    const h = state(provider, platform, t)
    if (h.circuit === 'closed') return { allow: true }
    if (h.circuit === 'half-open') {
      if ((h.halfOpenUsed || 0) < cfg.halfOpenMax) {
        h.halfOpenUsed = (h.halfOpenUsed || 0) + 1
        set(provider, platform, h)
        return { allow: true, halfOpen: true }
      }
      return { allow: false, reason: 'half-open 探测中' }
    }
    return { allow: false, reason: '熔断冷却中（' + Math.ceil((cfg.cooldownMs - (t - h.openedAt)) / 1000) + 's）' }
  }

  function recordOk(provider, platform, t = now()) {
    const h = get(provider, platform)
    h.ok++; h.consecutiveFail = 0; h.circuit = 'closed'; h.openedAt = 0; h.halfOpenUsed = 0; h.lastOkAt = t
    set(provider, platform, h)
  }

  function recordFail(provider, platform, kind = 'NET', msg = '', t = now()) {
    const h = get(provider, platform)
    h.fail++; h.consecutiveFail++; h.kinds[kind] = (h.kinds[kind] || 0) + 1; h.lastFailAt = t; h.lastError = String(msg).slice(0, 200)
    // AUTH / RISK 直接熔断且长冷却；RIGHT 不计入源健康（TRD §5）
    if (kind === 'RIGHT') { h.fail--; h.consecutiveFail = Math.max(0, h.consecutiveFail - 1); set(provider, platform, h); return h }
    if (kind === 'AUTH' || kind === 'RISK') { h.circuit = 'open'; h.openedAt = t }
    else if (h.consecutiveFail >= cfg.openAfter) { h.circuit = 'open'; h.openedAt = t }
    set(provider, platform, h)
    return h
  }

  async function persist() {
    if (!file) return
    const obj = {}
    for (const [k, v] of map) obj[k] = v
    await fs.mkdir(path.dirname(file), { recursive: true })
    await fs.writeFile(file, JSON.stringify(obj, null, 2), 'utf8')
  }

  async function load() {
    if (!file) return
    try {
      const raw = JSON.parse(await fs.readFile(file, 'utf8'))
      for (const [k, v] of Object.entries(raw)) map.set(k, v)
    } catch { /* 首次运行无文件 */ }
  }

  function snapshot() {
    const out = []
    for (const [, v] of map) out.push(Object.assign({}, v))
    return out
  }

  return { get, state, shouldAttempt, recordOk, recordFail, persist, load, snapshot, cfg }
}
