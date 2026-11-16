// 验证打包后的 musicSdk bundle 能真实搜索（Node 端，无设备）
import { readFileSync } from 'node:fs'

// bundle 是 IIFE，挂到 globalThis.__linMusicSdk
const code = readFileSync('./assets/lin/musicsdk.bundle.js', 'utf8')
// 提供浏览器环境缺失的最小依赖
globalThis.__linMd5 = (await import('./assets/lin/lin-md5.js')).default || 
  (await import('./assets/lin/lin-md5.js'))

// bundle 内部 require 我们的 shim，需要 __linBufFrom / __linZlib / __linBlockCiphers
globalThis.__linBufFrom = (u8) => Buffer.from(u8)
const rt = await import('./assets/lin/lin-runtime.js')
globalThis.__linZlib = rt

const aesSrc = readFileSync('./assets/lin/musicsdk-shim/aes.js', 'utf8')
globalThis.__linBlockCiphers = await import('data:text/javascript;base64,' + Buffer.from(aesSrc).toString('base64'))

// 执行 bundle
try {
  (0, eval)(code)
} catch (e) {
  console.log('EXEC FAILED:', e.message)
  process.exit(1)
}

const sdk = globalThis.__linMusicSdk
console.log('bundle 加载:', sdk ? 'OK' : 'FAILED')
console.log('可用平台:', sdk ? Object.keys(sdk.sources || {}).join(',') : '-')

// 尝试真实搜索（需要出网）
for (const p of ['kg']) {
  try {
    const r = await sdk.search(p, '晴天', 1, 3)
    console.log(`  ${p} 搜索 =>`, JSON.stringify(r).slice(0, 300))
  } catch (e) {
    console.log(`  ${p} 搜索失败:`, e.message.slice(0, 200))
  }
}