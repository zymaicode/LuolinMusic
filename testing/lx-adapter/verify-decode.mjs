// 解码验证：把取回的 mp3 真正解码为 PCM，检查是否为有内容的音频（而非静音/垃圾）
// 运行：node verify-decode.mjs [file]
import fs from 'node:fs/promises'
import { MPEGDecoder } from 'mpg123-decoder'

const file = process.argv[2] || './.cache/play-test.mp3'
const buf = await fs.readFile(file)
const decoder = new MPEGDecoder()
await decoder.ready

const { channelData, samplesDecoded, sampleRate, errors } = decoder.decode(new Uint8Array(buf))
decoder.free()

console.log('decoded samples: ' + samplesDecoded + '  sampleRate=' + sampleRate + '  channels=' + channelData.length)
if (errors && errors.length) console.log('decode errors: ' + errors.length + ' (first: ' + JSON.stringify(errors[0]) + ')')

const ch = channelData[0]
if (!ch || !ch.length) { console.log('RESULT: FAIL 没有解码出任何样本'); process.exit(1) }

let sum = 0, peak = 0, nonZero = 0
for (let i = 0; i < ch.length; i++) {
  const v = ch[i]
  sum += v * v
  const a = Math.abs(v)
  if (a > peak) peak = a
  if (a > 0.001) nonZero++
}
const rms = Math.sqrt(sum / ch.length)
const dur = samplesDecoded / sampleRate
console.log('duration=' + dur.toFixed(2) + 's  rms=' + rms.toFixed(4) + '  peak=' + peak.toFixed(3) + '  非静音占比=' + (100 * nonZero / ch.length).toFixed(1) + '%')

if (rms > 0.01 && peak > 0.05) console.log('RESULT: OK 解码出真实音频内容（非静音）')
else console.log('RESULT: SUSPECT 解码结果近似静音')