// lx-adapter runtime: lx.* 注入面（对齐上游契约）
//
// 契约来源（已 read）：
//   open-source/lx-music-desktop/src/main/modules/userApi/renderer/preload.js
//     :192 exposeInMainWorld('lx', {...})   :194 request(url, opts, cb)
//     :243 send(eventName, data)            :263 on(eventName, handler)
//     :273 utils.crypto{aesEncrypt,rsaEncrypt,randomBytes,md5}
//     :290 utils.buffer{from,bufToString}   :298 utils.zlib{inflate,deflate}
//     :317 currentScriptInfo  :325 version '2.0.0'  :326 env 'desktop'
//     :128 handleInit 校验 sources/actions/qualitys
//     :68  handleRequest 派发 {source, action, info}
//     :77-101 返回值校验（musicUrl ≤2048 且 http(s)；lyric 各字段长度上限）

import crypto from 'node:crypto'
import zlib from 'node:zlib'

export const EVENT_NAMES = { request: 'request', inited: 'inited', updateAlert: 'updateAlert' }

const ALL_SOURCES = ['kw', 'kg', 'tx', 'wy', 'mg', 'local']
const SUPPORT_QUALITYS = {
  kw: ['128k', '320k', 'flac', 'flac24bit'],
  kg: ['128k', '320k', 'flac', 'flac24bit'],
  tx: ['128k', '320k', 'flac', 'flac24bit'],
  wy: ['128k', '320k', 'flac', 'flac24bit'],
  mg: ['128k', '320k', 'flac', 'flac24bit'],
  local: [],
}
const SUPPORT_ACTIONS = {
  kw: ['musicUrl'], kg: ['musicUrl'], tx: ['musicUrl'],
  wy: ['musicUrl'], mg: ['musicUrl'],
  local: ['musicUrl', 'lyric', 'pic'],
}

const verifyLyricInfo = (info) => {
  if (typeof info !== 'object' || typeof info.lyric !== 'string') throw new Error('failed')
  if (info.lyric.length > 51200) throw new Error('failed')
  return {
    lyric: info.lyric,
    tlyric: typeof info.tlyric === 'string' && info.tlyric.length < 5120 ? info.tlyric : null,
    rlyric: typeof info.rlyric === 'string' && info.rlyric.length < 5120 ? info.rlyric : null,
    lxlyric: typeof info.lxlyric === 'string' && info.lxlyric.length < 8192 ? info.lxlyric : null,
  }
}

export function createLx({ scriptInfo = {}, fetchImpl = globalThis.fetch, timeoutMs = 60000 } = {}) {
  const state = {
    inited: false,
    apiInfo: null,
    requestHandler: null,
    updateAlert: null,
    initedPromise: null,
    resolveInited: null,
    rejectInited: null,
  }
  state.initedPromise = new Promise((resolve, reject) => {
    state.resolveInited = resolve
    state.rejectInited = reject
  })

  const request = (url, opts = {}, callback = () => {}) => {
    const { method = 'get', headers, body, form, formData } = opts
    const cap = typeof opts.timeout === 'number' && opts.timeout > 0 ? Math.min(opts.timeout, 60000) : timeoutMs
    const controller = new AbortController()
    const init = { method: String(method).toUpperCase(), headers: Object.assign({}, headers), redirect: 'follow' }
    if (body != null) init.body = typeof body === 'string' ? body : JSON.stringify(body)
    else if (form) { init.body = new URLSearchParams(form).toString(); init.headers['Content-Type'] = 'application/x-www-form-urlencoded' }
    else if (formData) { init.body = new URLSearchParams(formData).toString(); init.headers['Content-Type'] = 'application/x-www-form-urlencoded' }
    init.signal = AbortSignal.timeout(cap)
    fetchImpl(url, init).then(async (res) => {
      const raw = Buffer.from(await res.arrayBuffer())
      const text = raw.toString('utf8')
      let parsed = text
      try { parsed = JSON.parse(text) } catch (_) { /* 保持原文 */ }
      callback.call(null, null, {
        statusCode: res.status,
        statusMessage: res.statusText,
        headers: Object.fromEntries(res.headers.entries()),
        bytes: raw.length,
        raw,
        body: parsed,
      }, parsed)
    }).catch((err) => callback.call(null, err, null, null))
    return () => controller.abort()
  }

  const send = (eventName, data) => new Promise((resolve, reject) => {
    if (eventName === EVENT_NAMES.inited) {
      if (state.inited) return reject(new Error('Script is inited'))
      state.inited = true
      try {
        const info = { sources: {} }
        for (const source of ALL_SOURCES) {
          const userSource = data && data.sources ? data.sources[source] : null
          if (!userSource || userSource.type !== 'music') continue
          info.sources[source] = {
            type: 'music',
            actions: (SUPPORT_ACTIONS[source] || []).filter((a) => (userSource.actions || []).includes(a)),
            qualitys: (SUPPORT_QUALITYS[source] || []).filter((q) => (userSource.qualitys || []).includes(q)),
          }
        }
        state.apiInfo = info
        state.resolveInited(info)
        return resolve()
      } catch (err) {
        state.rejectInited(err)
        return reject(err)
      }
    }
    if (eventName === EVENT_NAMES.updateAlert) {
      if (state.updateAlert) return reject(new Error('The update alert can only be called once.'))
      if (!data || typeof data.log !== 'string') return reject(new Error('log is required.'))
      state.updateAlert = { log: data.log.slice(0, 1024), updateUrl: data.updateUrl }
      return resolve()
    }
    return reject(new Error('The event is not supported: ' + eventName))
  })

  const on = (eventName, handler) => {
    if (eventName !== EVENT_NAMES.request) return Promise.reject(new Error('The event is not supported: ' + eventName))
    state.requestHandler = handler
    return Promise.resolve()
  }

  const utils = {
    crypto: {
      aesEncrypt(buffer, mode, key, iv) {
        const cipher = crypto.createCipheriv(mode, key, iv)
        return Buffer.concat([cipher.update(buffer), cipher.final()])
      },
      aesDecrypt(buffer, mode, key, iv) {
        const decipher = crypto.createDecipheriv(mode, key, iv)
        return Buffer.concat([decipher.update(buffer), decipher.final()])
      },
      rsaEncrypt(buffer, key) {
        const padded = Buffer.concat([Buffer.alloc(128 - buffer.length), buffer])
        return crypto.publicEncrypt({ key, padding: crypto.constants.RSA_NO_PADDING }, padded)
      },
      randomBytes(size) { return crypto.randomBytes(size) },
      md5(str) { return crypto.createHash('md5').update(str).digest('hex') },
    },
    buffer: {
      from(...args) { return Buffer.from(...args) },
      bufToString(buf, format) { return Buffer.from(buf, 'binary').toString(format) },
    },
    zlib: {
      inflate: (buf) => new Promise((res, rej) => zlib.inflate(buf, (e, d) => (e ? rej(new Error(e.message)) : res(d)))),
      inflateRaw: (buf) => new Promise((res, rej) => zlib.inflateRaw(buf, (e, d) => (e ? rej(new Error(e.message)) : res(d)))),
      deflate: (data) => new Promise((res, rej) => zlib.deflate(data, (e, d) => (e ? rej(new Error(e.message)) : res(d)))),
      deflateRaw: (data) => new Promise((res, rej) => zlib.deflateRaw(data, (e, d) => (e ? rej(new Error(e.message)) : res(d)))),
    },
  }

  const lx = {
    EVENT_NAMES,
    request,
    send,
    on,
    utils,
    currentScriptInfo: scriptInfo,
    version: '2.0.0',
    env: 'desktop',
  }

  async function dispatch({ source, action, info }) {
    if (!state.requestHandler) throw new Error('Request event is not defined')
    const response = await state.requestHandler.call(null, { source, action, info })
    if (action === 'musicUrl') {
      if (typeof response !== 'string' || response.length > 2048 || !/^https?:/.test(response)) throw new Error('failed')
      return { source, action, data: { type: info && info.type, url: response } }
    }
    if (action === 'lyric') return { source, action, data: verifyLyricInfo(response) }
    if (action === 'pic') {
      if (typeof response !== 'string' || response.length > 2048 || !/^https?:/.test(response)) throw new Error('failed')
      return { source, action, data: response }
    }
    throw new Error('unknown action: ' + action)
  }

  return { lx, state, dispatch }
}
