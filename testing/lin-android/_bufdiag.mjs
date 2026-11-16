import { readFileSync } from 'node:fs'
import vm from 'node:vm'

const sandbox = { console, TextEncoder, TextDecoder, Uint8Array, ArrayBuffer, Math, String, Object, Array, Error, JSON }
sandbox.window = sandbox; sandbox.globalThis = sandbox
vm.createContext(sandbox)
vm.runInContext(readFileSync('./assets/lin/lin-buffer.js', 'utf8'), sandbox, { filename: 'lin-buffer.js' })

const LB = sandbox.window.LinBuffer.LinBuffer
const u8 = Buffer.from('{"status":1,"data":"x"}', 'utf8')
const ab = u8.buffer.slice(u8.byteOffset, u8.byteOffset + u8.byteLength)

const x = LB.from(ab)
console.log('len:', x.length, '| isLB:', x instanceof LB)
console.log('toString("utf8"):', JSON.stringify(x.toString('utf8')))
console.log('toString(no arg):', JSON.stringify(x.toString()))
console.log('proto has toString:', Object.prototype.hasOwnProperty.call(Object.getPrototypeOf(x), 'toString'))
console.log('global Buffer is LB:', sandbox.Buffer === LB)
