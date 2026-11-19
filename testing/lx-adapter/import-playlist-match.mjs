// T-031 智能歌单导入 - 匹配向导（PRD F-021 / TRD §14）
// 消费 T-030 解析结果，对每首用落雪搜索做候选匹配，输出预览报告。
// 只读报告，不实际写入歌单（导入落点由调用方/UI 决定）。
// 用法: node --import ./register.mjs import-playlist-match.mjs <歌单链接> [--limit N]

import kgSearch from './vendor/lx-kernel-desktop/utils/musicSdk/kg/musicSearch.js'

process.on('unhandledRejection', () => {})

function normalize(s) { return String(s || '').toLowerCase().replace(/[\s\p{P}\p{S}]/gu, '') }
function parseSec(v) { if (typeof v === 'number') return v; const m = /^(\d+):(\d+)$/.exec(String(v||'')); return m ? +m[1]*60 + +m[2] : 0 }

// 匹配评分（对齐 TRD §7.1 简化版）：标题+40 歌手+25 时长≤3s+20；≥80精确/60~79疑似/<60未匹配
function score(target, cand) {
  let s = 0
  if (normalize(target.name) === normalize(cand.name)) s += 40
  const ta = normalize(target.singer), ca = normalize(cand.singer)
  if (ta && ca && (ta.includes(ca) || ca.includes(ta))) s += 25
  const d = Math.abs(parseSec(target.interval) - parseSec(cand.interval))
  if (d <= 3) s += 20; else if (d <= 8) s += 8; else return 0
  return s
}

const args = process.argv.slice(2)
const link = args.find((a) => !a.startsWith('--'))
const li = args.indexOf('--limit'); const LIMIT = li >= 0 ? Number(args[li+1]) : 10
if (!link) { console.log('用法: node --import ./register.mjs import-playlist-match.mjs <链接> [--limit N]'); process.exit(0) }

// 先解析（复用 T-030）
const { execSync } = await import('node:child_process')
let parsed
try {
  const raw = execSync(`node --import ./register.mjs import-playlist-parse.mjs "${link}"`, { encoding: 'utf8', timeout: 30000 })
  parsed = JSON.parse(raw.slice(raw.indexOf('{')))
} catch (e) { console.log(JSON.stringify({ ok: false, error: '解析失败: ' + String(e.message).slice(0, 80) })); process.exit(0) }
if (!parsed.ok) { console.log(JSON.stringify(parsed)); process.exit(0) }

const targets = parsed.list.slice(0, LIMIT)
const rows = []
for (const t of targets) {
  let best = null, bestScore = 0
  try {
    const res = await Promise.race([
      kgSearch.search(`${t.name} ${t.singer}`, 1, 5),
      new Promise((_, r) => setTimeout(() => r(new Error('to')), 8000)),
    ])
    for (const c of (res.list || [])) { const sc = score(t, c); if (sc > bestScore) { bestScore = sc; best = c } }
  } catch {}
  const verdict = bestScore >= 80 ? 'exact' : bestScore >= 60 ? 'likely' : 'missing'
  rows.push({ name: t.name, singer: t.singer, verdict, score: bestScore,
    match: best ? { name: best.name, singer: best.singer, hash: best.hash, qualitys: Object.keys(best._types||{}) } : null })
  await new Promise((r) => setTimeout(r, 200)) // 限速
}
const report = {
  ok: true, source: { platform: parsed.platform, name: parsed.info?.name, total: parsed.count },
  sampled: targets.length,
  summary: {
    exact: rows.filter((r) => r.verdict === 'exact').length,
    likely: rows.filter((r) => r.verdict === 'likely').length,
    missing: rows.filter((r) => r.verdict === 'missing').length,
  },
  rows,
}
console.log(JSON.stringify(report, null, 2))