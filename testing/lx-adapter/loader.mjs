// lx-adapter 解析钩子：补齐上游省略的扩展名
//
// 原因：上游由 webpack/vite 打包，import 省略 .js 后缀；Node ESM 原生不做扩展名补全。
//       Node 24 已移除 --experimental-specifier-resolution=node，故用 resolve hook 实现。
// 约束：只对相对路径生效，且只在原生解析失败时兜底（不改变正常解析结果）。

import { existsSync } from 'node:fs'
import path from 'node:path'
import { fileURLToPath, pathToFileURL } from 'node:url'

const CANDIDATES = (target) => [
  target + '.js',
  target + '.mjs',
  target + '.ts',
  path.join(target, 'index.js'),
  path.join(target, 'index.ts'),
]

export async function resolve(specifier, context, nextResolve) {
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
