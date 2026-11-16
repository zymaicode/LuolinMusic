import crypto from 'node:crypto'
import { readFileSync } from 'node:fs'
const src = readFileSync('./assets/lin/musicsdk-shim/aes.js', 'utf8')
const mod = await import('data:text/javascript;base64,' + Buffer.from(src).toString('base64'))
const { aesEcbEncrypt, aesEcbDecrypt } = mod

const key = Uint8Array.from([0x00,0x01,0x02,0x03,0x04,0x05,0x06,0x07,0x08,0x09,0x0a,0x0b,0x0c,0x0d,0x0e,0x0f])
const pt = Uint8Array.from([0x00,0x11,0x22,0x33,0x44,0x55,0x66,0x77,0x88,0x99,0xaa,0xbb,0xcc,0xdd,0xee,0xff])

const ct = aesEcbEncrypt(pt, key)
console.log('my encrypt :', Buffer.from(ct).toString('hex'))
const nc = crypto.createCipheriv('aes-128-ecb', key, null).update(Buffer.from(pt))
console.log('node encrypt:', nc.toString('hex'))

const dec = aesEcbDecrypt(Uint8Array.from(ct), key)
console.log('my decrypt :', Buffer.from(dec).toString('hex'))
console.log('want plain :', Buffer.from(pt).toString('hex'))

// 用 node 解密我的密文
const nd = crypto.createDecipheriv('aes-128-ecb', key, null).update(Buffer.from(ct))
console.log('node dec(my ct):', nd.toString('hex'))