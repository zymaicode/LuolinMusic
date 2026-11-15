// lx-adapter 解析钩子：补齐上游省略的扩展名
//
// 原因：上游由 webpack/vite 打包，import 省略 .js 后缀；Node ESM 原生不做扩展名补全。
//       Node 24 已移除 --experimental-specifier-resolution=node，故用 resolve hook 实现。
// 约束：只对相对路径生效，且只在原生解析失败时兜底（不改变正常解析结果）。

import { existsSync } from 'node:fs'
import path from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

// 裸说明符映射（不依赖 node_modules —— npm install 会剪掉手写包）
const BARE_MAP = {
  '@renderer/utils': './shims/renderer-utils.mjs',
  '@renderer/store': './shims/renderer-store.mjs',
}

const CANDIDATES = (target) => [
  target + '.js',
  target + '.mjs',
  target + '.ts',
  path.join(target, 'index.js'),
  path.join(target, 'index.ts'),
]

export async function resolve(specifier, context, nextResolve) {
  if (BARE_MAP[specifier]) {
    return { url: new URL(BARE_MAP[specifier], import.meta.url).href, shortCircuit: true }
  }
  try {
    return await nextResolve(specifier, context)
  } catch (err) {
    if (!specifier.startsWith('.') || !context.parentURL) throw err
    const base = path.dirname(fileURLToPath(context.parentURL))
    const target = path.resolve(base, specifier)
    for (const file of CANDIDATES(target)) {
      if (existsSync(file)) return { url: pathToFileURL(file).href, shortCircuit: true }
    }
    throw err
  }
}