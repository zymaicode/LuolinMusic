// lx-adapter runtime: 在受限沙箱中执行第三方源脚本
//
// 设计目标（对应 TRD §22.3）：
//  - 无 require / 无 process / 无 fs / 无原生桥
//  - 只通过 lx.request 出网（可审计、可限速）
//  - 执行超时、脚本大小与返回值均由 runtime 侧校验

import vm from 'node:vm'
import { createLx } from './lx-runtime.mjs'

export function runSourceScript(scriptText, { scriptInfo = {}, fetchImpl, execTimeoutMs = 5000 } = {}) {
  const { lx, state, dispatch } = createLx({ scriptInfo, fetchImpl })

  const sandbox = {
    lx,
    console: {
      log: (...a) => console.log('[source]', ...a),
      info: (...a) => console.log('[source]', ...a),
      debug: (...a) => console.log('[source]', ...a),
      warn: (...a) => console.warn('[source]', ...a),
      error: (...a) => console.error('[source]', ...a),
      group: (...a) => console.log('[source]', ...a),
      groupCollapsed: (...a) => console.log('[source]', ...a),
      groupEnd: () => {},
      table: (...a) => console.log('[source]', ...a),
      time: (label) => console.time('[source]' + (label || '')),
      timeEnd: (label) => console.timeEnd('[source]' + (label || '')),
      assert: (cond, ...a) => { if (!cond) console.error('[source] assert failed', ...a) },
      trace: () => {},
      dir: (...a) => console.log('[source]', ...a),
    },
    setTimeout,
    clearTimeout,
    setInterval,
    clearInterval,
    URL,
    URLSearchParams,
    TextEncoder,
    TextDecoder,
    Buffer,
    atob: (s) => Buffer.from(s, 'base64').toString('binary'),
    btoa: (s) => Buffer.from(s, 'binary').toString('base64'),
    JSON,
    Math,
    Date,
    Promise,
    // 明确不注入：require / process / fs / global / fetch
  }
  sandbox.window = sandbox
  sandbox.self = sandbox
  sandbox.globalThis = sandbox

  const context = vm.createContext(sandbox, { name: 'lx-source' })
  try {
    vm.runInContext(scriptText, context, { timeout: execTimeoutMs, filename: (scriptInfo.name || 'source') + '.js' })
  } catch (err) {
    throw new Error('脚本执行失败: ' + (err && err.message ? err.message : err))
  }

  return {
    lx,
    state,
    dispatch,
    waitInited: () => state.initedPromise,
    ctx: context,
  }
}