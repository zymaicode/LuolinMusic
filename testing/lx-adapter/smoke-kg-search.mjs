// 冒烟测试：用 vendor 的落雪 kg 源码（零改动）发起一次真实搜索
import kg from './vendor/lx-kernel-desktop/utils/musicSdk/kg/musicSearch.js'

const kw = process.argv[2] || '晴天 周杰伦'
const t0 = Date.now()
try {
  const body = await kg.musicSearch(kw, 1, 3)
  const ms = Date.now() - t0
  const lists = body && body.data && body.data.lists ? body.data.lists : []
  console.log('OK latencyMs=' + ms + ' error_code=' + (body && body.error_code) + ' total=' + (body && body.data && body.data.total) + ' lists=' + lists.length)
  for (const it of lists.slice(0, 3)) {
    console.log(JSON.stringify({
      name: it.SongName,
      singers: (it.Singers || []).map((s) => s.name).join('/'),
      duration: it.Duration,
      hash128: it.FileHash,
      hash320: it.HQFileHash,
      audioid: it.Audioid,
    }))
  }
} catch (e) {
  console.log('FAILED after ' + (Date.now() - t0) + 'ms: ' + (e && e.message ? e.message : e))
  if (e && e.code) console.log('code=' + e.code)
  process.exitCode = 1
}
