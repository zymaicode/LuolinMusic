// esbuild inject：给 browser 环境补最小 process
export const process = globalThis.process || {
  versions: { app: '2.12.6' },
  env: { NODE_ENV: 'production' },
  platform: 'android',
  nextTick: (fn) => setTimeout(fn, 0),
}
