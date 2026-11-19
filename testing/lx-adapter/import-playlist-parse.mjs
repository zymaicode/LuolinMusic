// T-030 智能歌单导入 - 解析层（PRD F-021 / TRD §14）
// 输入任意分享文本 → 抽URL → 识别平台 → 调落雪 songList → 输出归一曲目。
// 复用 vendor musicSdk 的 songList（源码零改动，铁律8）；adapter shim 接管请求。
// 用法: node --import ./register.mjs import-playlist-parse.mjs <分享链接或文本>

// 按需动态 import（静态 import 全部平台会被无关平台的缺失依赖拖垮）

process.on('unhandledRejection', (e) => console.log('[warn] ' + (e && e.message ? e.message : e)))

// 平台识别（顺序敏感：先专有域名，后通用ID参数）
function detectPlatform(text) {
  const s = String(text || '')
  if (/y\.qq\.com|i\.y\.qq\.com|qq\.com\/.*playlist|\/playlist\/\d+/.test(s)) return 'tx'
  if (/music\.163\.com|163\.com|music\.163/.test(s)) return 'wy'
  if (/kuwo\.cn|kwmusic/.test(s)) return 'kw'
  if (/kugou\.com|kg\.qq|kugou/.test(s)) return 'kg'
  if (/migu\.cn|migu/.test(s)) return 'mg'
  return null
}

// 抽 URL（取第一个 http(s)）
function extractUrl(text) {
  const m = String(text || '').match(/https?:\/\/[^\s\u4e00-\u9fa5，。！？"']+/);
  return m ? m[0] : null
}

// 从 URL/文本抽歌单 ID（按平台正则）
function extractId(platform, text) {
  const s = String(text || '')
  const pats = {
    tx: [/\/playlist\/(\d+)/, /[?&]id=(\d+)/],
    wy: [/[?&]id=(\d+)/, /\/playlist\/(\d+)/],
    kw: [/\/playlist(?:_detail)?\/(\d+)/],
    kg: [/[?&]id=(\d+)/, /\/(\d+)\.html/],
  }
  for (const re of (pats[platform] || [])) { const m = s.match(re); if (m) return m[1] }
  return null
}

const SONG_PATHS = {
  tx: './vendor/lx-kernel-desktop/utils/musicSdk/tx/songList.js',
  wy: './vendor/lx-kernel-desktop/utils/musicSdk/wy/songList.js',
  kw: './vendor/lx-kernel-desktop/utils/musicSdk/kw/songList.js',
  kg: './vendor/lx-kernel-desktop/utils/musicSdk/kg/songList.js',
}

async function parse(input) {
  const platform = detectPlatform(input)
  if (!platform) return { ok: false, error: '无法识别平台（支持QQ音乐/网易云/酷我/酷狗分享链接）' }
  const url = extractUrl(input)
  const id = extractId(platform, url || input)
  if (!id) return { ok: false, error: `未能从链接抽出 ${platform} 歌单ID` }
  let mod
  try { mod = (await import(SONG_PATHS[platform])).default }
  catch (e) { return { ok: false, error: `${platform} songList 加载失败: ${String(e.message).slice(0, 60)}` } }
  if (!mod || typeof mod.getListDetail !== 'function') return { ok: false, error: `${platform} songList 不可用` }
  try {
    const res = await Promise.race([
      mod.getListDetail(id),
      new Promise((_, r) => setTimeout(() => r(new Error('getListDetail 超时 20s')), 20000)),
    ])
    const list = (res.list || []).map((s) => ({
      id: s.songmid || s.hash || s.id, name: s.name, singer: s.singer,
      album: s.albumName || s.album || '', interval: s.interval, _interval: s._interval,
      source: platform, hash: s.hash || '', songmid: s.songmid || '',
      qualitys: Object.keys(s._types || {}),
    }))
    return { ok: true, platform, id, info: res.info || {}, count: list.length, list }
  } catch (e) { return { ok: false, error: '拉歌单失败: ' + String(e.message).slice(0, 100) } }
}

const input = process.argv.slice(2).join(' ')
if (!input) { console.log('用法: node --import ./register.mjs import-playlist-parse.mjs <分享链接>'); process.exit(0) }
const r = await parse(input)
console.log(JSON.stringify(r, null, 2))