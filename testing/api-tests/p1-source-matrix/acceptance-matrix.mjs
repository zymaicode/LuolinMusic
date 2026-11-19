// v0.1.0 量化验收矩阵（PRD §10.1）—— 洛林侧自动化部分
//
// 口径说明（反幻觉，CLAUDE §6.3）：
// - 本脚本实测：洛林侧多平台「搜索→取链→Range内容探测」的覆盖率(M1洛林侧)、命中、延迟P95(M2a)。
// - 双源 M1b(并列展示)、M2b(起播)、M3(误配)、M4/M5(红线) 无法在此 Node 环境实测，
//   由真机既有证据佐证（见报告），不伪造数字。
// - 样本规模：五类各4首=20首（PRD目标200首；缩减理由见报告：限速红线+社区源稳定性）。
// 运行：node --import ./register.mjs acceptance-matrix.mjs [--rate 350]

import { fileURLToPath } from 'node:url'
import fs from 'node:fs'
import { fetchScript, validateScript, cacheScript, loadCachedScript } from '../../lx-adapter/runtime/loader.mjs'
import { runSourceScript } from '../../lx-adapter/runtime/host.mjs'
import kgSearch from '../../lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/kg/musicSearch.js'
import kwSearch from '../../lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/kw/musicSearch.js'
import txSearch from '../../lx-adapter/vendor/lx-kernel-desktop/utils/musicSdk/tx/musicSearch.js'

process.on('unhandledRejection', () => {})

const BASE = 'https://raw.githubusercontent.com/pdone/lx-music-source/main'
const MIRROR = 'https://gh-proxy.org/raw.githubusercontent.com/pdone/lx-music-source/main'
const SOURCES = ['xinglan', 'xinghai', 'helloworld']
const SEARCHERS = { kg: kgSearch, kw: kwSearch, tx: txSearch }
const cacheDir = fileURLToPath(new URL('../../lx-adapter/.cache/sources', import.meta.url))

// 五类样本关键词（覆盖热门/冷门/无损/VIP/下架意图；真实分类以搜索返回为准）
const SAMPLES = [
  { cat: '热门', kw: '晴天 周杰伦' },
  { cat: '热门', kw: '孤勇者 陈奕迅' },
  { cat: '热门', kw: '起风了 买辣椒也用券' },
  { cat: '热门', kw: '海阔天空 Beyond' },
  { cat: '冷门', kw: '漠河舞厅 柳爽' },
  { cat: '冷门', kw: '大鱼 周深' },
  { cat: '冷门', kw: 'ifndef' },
  { cat: '冷门', kw: '房东的猫 云烟成雨' },
  { cat: '无损意图', kw: '加州旅馆 flac' },
  { cat: '无损意图', kw: '渡口 蔡琴 flac' },
  { cat: '无损意图', kw: '梁祝 flac' },
  { cat: '无损意图', kw: '阿姐鼓 flac' },
  { cat: 'VIP意图', kw: '晴天 周杰伦 VIP' },
  { cat: 'VIP意图', kw: '七里香 周杰伦' },
  { cat: 'VIP意图', kw: '稻香 周杰伦' },
  { cat: 'VIP意图', kw: '告白气球 周杰伦' },
  { cat: '下架意图', kw: '以父之名 周杰伦' },
  { cat: '下架意图', kw: '夜曲 周杰伦' },
  { cat: '下架意图', kw: '听妈妈的话 周杰伦' },
  { cat: '下架意图', kw: '青花瓷 周杰伦' },
];

const args = process.argv.slice(2)
const rateIdx = args.indexOf('--rate')
const RATE = rateIdx >= 0 ? Number(args[rateIdx + 1]) || 350 : 350
const limitIdx = args.indexOf('--limit')
const LIMIT = limitIdx >= 0 ? Number(args[limitIdx + 1]) || 0 : 0 // 0=全量
const startIdx = args.indexOf('--start')
const START = startIdx >= 0 ? Number(args[startIdx + 1]) || 0 : 0
const endIdx = args.indexOf('--end')
const END = endIdx >= 0 ? Number(args[endIdx + 1]) || 0 : 0 // 0=到末尾
const outIdx = args.indexOf('--out')
const OUTFILE = outIdx >= 0 ? args[outIdx + 1] : null
const emit = (s) => { console.log(s); if (OUTFILE) fs.appendFileSync(OUTFILE, s + '\n') }
const sleep = (ms) => new Promise((r) => setTimeout(r, ms))

// 加载源脚本（优先缓存，无则拉取+镜像fallback）
async function loadSources() {
  const out = []
  for (const name of SOURCES) {
    let text = await loadCachedScript(cacheDir, 'builtin:' + name)
    if (!text) {
      for (const u of [BASE + '/' + name + '/latest.js', MIRROR + '/' + name + '/latest.js']) {
        try { const f = await fetchScript(u, { timeoutMs: 25000 }); text = f.text; await cacheScript(cacheDir, 'builtin:' + name, text); break } catch {}
      }
    }
    if (!text) { out.push({ name, error: '无法获取脚本' }); continue }
    try {
      const meta = validateScript(text)
      const host = runSourceScript(text, { scriptInfo: meta.info })
      await Promise.race([host.waitInited(), new Promise((_, r) => setTimeout(() => r(new Error('init to')), 5000))])
      out.push({ name, host })
    } catch (e) { out.push({ name, error: 'init: ' + String(e.message).slice(0, 40) }) }
  }
  return out
}

// Range 探测：200/206 + audio/* 即算拿到可用音频流
async function probe(url) {
  const t0 = Date.now()
  try {
    const r = await fetch(url, { headers: { Range: 'bytes=0-1023', 'User-Agent': 'Mozilla/5.0' }, signal: AbortSignal.timeout(5000) })
    const ct = (r.headers.get('content-type') || '').toLowerCase()
    const audioOk = ct.includes('audio/') || ct.includes('video/') || ct.includes('application/octet-stream')
    return { ok: (r.status === 200 || r.status === 206) && audioOk, ms: Date.now() - t0, status: r.status, ct }
  } catch (e) { return { ok: false, ms: Date.now() - t0, status: 0, ct: 'ERR:' + String(e.name || e.message).slice(0, 20) } }
}

function parseInterval(v) { if (typeof v === 'number') return v; const m = /^(\d+):(\d+)$/.exec(String(v || '').trim()); return m ? +m[1] * 60 + +m[2] : 0 }

async function main() {
  emit('# v0.1.0 验收矩阵 - 洛林侧自动化部分')
  emit('# 样本=' + SAMPLES.length + ' 平台=kg/kw/tx 源=' + SOURCES.join(',') + ' rate=' + RATE + 'ms')
  const sources = await loadSources()
  emit('# 已加载源: ' + sources.map((s) => s.name + (s.error ? '(' + s.error + ')' : '')).join(', '))

  const rows = []
  let seq = 0
  const pool = LIMIT > 0 ? SAMPLES.slice(0, LIMIT) : SAMPLES
  const samples = (END > 0 ? pool.slice(START, END) : pool.slice(START))
  for (const sample of samples) {
    for (const platform of Object.keys(SEARCHERS)) {
      // 搜索该平台
      let song = null
      try {
        const res = await SEARCHERS[platform].search(sample.kw, 1, 5)
        song = (res.list || []).find((s) => s._types && Object.keys(s._types).length) || (res.list || [])[0]
      } catch {}
      if (!song) { rows.push({ seq: ++seq, cat: sample.cat, kw: sample.kw, platform, source: '-', searched: false, ok: false, ms: 0, err: '搜索无结果' }); await sleep(RATE); continue }
      // 完整透传搜索返回的归一歌曲对象（T-085 教训：脚本需要 songId/strMediaMid/逐音质hash 等，
      // 手工挑字段会漏导致误判为源故障）。只替换 img/typeUrl 占位。
      const oldInfo = { ...song, img: song.img || '', typeUrl: song.typeUrl || {} }
      for (const src of sources) {
        if (src.error) continue
        // 用 dispatch 实测；不支持的平台会抛错并计入失败（符合预期）
        const q = '128k'
        const t0 = Date.now()
        let dispatchMs = 0
        let url = '', err = ''
        try {
          const out = await Promise.race([
            src.host.dispatch({ source: platform, action: 'musicUrl', info: { type: q, musicInfo: oldInfo } }),
            new Promise((_, r) => setTimeout(() => r(new Error('dispatch to 6s')), 6000)),
          ])
          url = out?.data?.url || ''
          dispatchMs = Date.now() - t0
          if (!url) err = '无URL'
        } catch (e) { err = String(e.message).slice(0, 40) }
        let pr = { ok: false, ms: 0, status: 0, ct: '' }
        if (url) pr = await probe(url)
        rows.push({ seq: ++seq, cat: sample.cat, kw: sample.kw, platform, source: src.name,
          searched: true, ok: pr.ok, ms: Date.now() - t0, dispatchMs, probeMs: pr.ms, err: err || (pr.ok ? '' : pr.ct), status: pr.status })
        await sleep(RATE)
      }
    }
    emit('# progress: ' + (START + samples.indexOf(sample)) + '/' + (END || SAMPLES.length) + ' rows=' + rows.length)
  }

  // 统计
  const p95 = (arr) => { if (!arr.length) return 0; const s = [...arr].sort((a, b) => a - b); return s[Math.min(s.length - 1, Math.ceil(s.length * 0.95) - 1)] }
  const okRows = rows.filter((r) => r.ok)
  const byPlatform = {}
  for (const p of ['kg', 'kw', 'tx']) {
    const pr = rows.filter((r) => r.platform === p)
    byPlatform[p] = { total: pr.length, ok: pr.filter((r) => r.ok).length,
      p95ms: p95(pr.filter((r) => r.ok).map((r) => r.ms)),
      p95DispatchMs: p95(pr.filter((r) => r.ok).map((r) => r.dispatchMs)) }
  }
  const byCat = {}
  for (const c of ['热门', '冷门', '无损意图', 'VIP意图', '下架意图']) {
    const cr = rows.filter((r) => r.cat === c)
    byCat[c] = { total: cr.length, ok: cr.filter((r) => r.ok).length }
  }
  emit('\n# RESULT JSON')
  emit(JSON.stringify({
    sampleCount: samples.length, totalAttempts: rows.length,
    okAttempts: okRows.length, coverageAll: +(okRows.length / rows.length * 100).toFixed(1),
    byPlatform, byCat, p95OkMs: p95(okRows.map((r) => r.ms)),
    p95DispatchMs: p95(okRows.map((r) => r.dispatchMs)), p95ProbeMs: p95(okRows.map((r) => r.probeMs)),
  }, null, 2))
  emit('\n# 明细（全量）')
  emit('seq|cat|platform|source|ok|ms|dispatchMs|probeMs|err')
  for (const r of rows) emit([r.seq, r.cat, r.platform, r.source, r.ok, r.ms, r.dispatchMs, r.probeMs, r.err].join('|'))
}
main().catch((e) => { console.error('FATAL', e); process.exitCode = 1 })