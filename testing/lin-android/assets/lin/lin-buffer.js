/**
 * 洛林运行时：最小 Buffer 实现（供 musicSdk 使用）
 *
 * musicSdk 多处用 Buffer.from(x).toString('base64'|'hex'|'utf8')。
 * WebView 无 Buffer，这里提供**够用的子集**，不改 musicSdk 源码。
 * 支持：from(string|Uint8Array|Array|Buffer)、toString(enc)、concat、alloc。
 */

const B64C = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/';

class LinBuffer extends Uint8Array {
  static from(v, enc) {
    if (typeof v === 'string') {
      if (enc === 'base64') return new LinBuffer(b64d(v));
      if (enc === 'hex') return new LinBuffer(hexd(v));
      return new LinBuffer(new TextEncoder().encode(v));
    }
    if (v instanceof Uint8Array) return new LinBuffer(v);
    if (Array.isArray(v)) return new LinBuffer(Uint8Array.from(v));
    if (v && v.buffer) return new LinBuffer(new Uint8Array(v.buffer, v.byteOffset, v.byteLength));
    return new LinBuffer(0);
  }
  static alloc(n, fill) {
    const b = new LinBuffer(n);
    if (fill !== undefined) b.fill(fill);
    return b;
  }
  static concat(list, total) {
    let n = total;
    if (n === undefined) { n = 0; for (const a of list) n += a.length; }
    const out = new LinBuffer(n);
    let off = 0;
    for (const a of list) { out.set(a, off); off += a.length; }
    return out;
  }
  static isBuffer(x) { return x instanceof LinBuffer; }
  toString(enc) {
    if (enc === 'base64') return b64e(this);
    if (enc === 'hex') {
      let s = '';
      for (let i = 0; i < this.length; i++) s += this[i].toString(16).padStart(2, '0');
      return s;
    }
    if (enc === 'binary' || enc === 'latin1') {
      let s = '';
      for (let i = 0; i < this.length; i++) s += String.fromCharCode(this[i]);
      return s;
    }
    return new TextDecoder().decode(this);
  }
  toJSON() { return { type: 'Buffer', data: Array.from(this) }; }
}

function b64e(u8) {
  let out = '', i;
  for (i = 0; i + 2 < u8.length; i += 3) {
    const n = (u8[i] << 16) | (u8[i+1] << 8) | u8[i+2];
    out += B64C[(n>>18)&63] + B64C[(n>>12)&63] + B64C[(n>>6)&63] + B64C[n&63];
  }
  const rem = u8.length - i;
  if (rem === 1) { const n = u8[i] << 16; out += B64C[(n>>18)&63] + B64C[(n>>12)&63] + '=='; }
  else if (rem === 2) { const n = (u8[i] << 16) | (u8[i+1] << 8); out += B64C[(n>>18)&63] + B64C[(n>>12)&63] + B64C[(n>>6)&63] + '='; }
  return out;
}

function b64d(str) {
  const clean = String(str).replace(/[^A-Za-z0-9+/=]/g, '');
  let pad = 0;
  if (clean.endsWith('==')) pad = 2; else if (clean.endsWith('=')) pad = 1;
  const len = (clean.length / 4) * 3 - pad;
  const out = new Uint8Array(len);
  let p2 = 0;
  for (let i = 0; i < clean.length; i += 4) {
    const n = (B64C.indexOf(clean[i]) << 18) | (B64C.indexOf(clean[i+1]) << 12) |
              ((B64C.indexOf(clean[i+2]) & 63) << 6) | (B64C.indexOf(clean[i+3]) & 63);
    if (p2 < len) out[p2++] = (n >> 16) & 255;
    if (p2 < len) out[p2++] = (n >> 8) & 255;
    if (p2 < len) out[p2++] = n & 255;
  }
  return out;
}

function hexd(h) {
  const out = new Uint8Array(h.length >> 1);
  for (let i = 0; i < out.length; i++) out[i] = parseInt(h.substr(i*2, 2), 16);
  return out;
}

function installBuffer(opts) {
  const force = opts && opts.force;
  // 注意：Node 里 globalThis.Buffer 已存在（原生 Buffer），
  // 若用 `if (!globalThis.Buffer)` 守卫，__linBufFrom 就不会注入，
  // 导致 shim 运行时崩溃。这里**无条件**注入 __linBufFrom；
  // Buffer 本体默认不覆盖（只有 force 时才换成我们的实现）。
  globalThis.__linBufFrom = (u8) => (force ? LinBuffer.from(u8) : Buffer.from(u8));
  if (force || !globalThis.Buffer) globalThis.Buffer = LinBuffer;
  return globalThis.Buffer;
}



// ---- 浏览器 <script> 兼容：把能力挂到 window（ES module 的 export 在普通 script 里不可用）----
if (typeof window !== 'undefined') {
  window.LinBuffer = { installBuffer: installBuffer, LinBuffer: LinBuffer }; window.__linBufFrom = null;
}
// 立即安装：bundle 是外部 <script>，会先于内联脚本执行，
// 因此不能等 runtime.html 里的内联初始化后再装 Buffer。
if (typeof window !== 'undefined') {
  try { installBuffer({ force: true }); } catch (e) { /* 交给 checkDeps 报出 */ }
}
