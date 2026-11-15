// 注册解析钩子（Node >= 20.6：node --import ./register.mjs <entry>）
import { register } from 'node:module'
register('./loader.mjs', import.meta.url)
