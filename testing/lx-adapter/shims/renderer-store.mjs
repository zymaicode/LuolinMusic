// 映射 @renderer/store -> 占位实现（musicSdk 只读取这些字段）
export const apiSource = { value: 'kg' }
export const userApi = { apis: {}, status: false, message: '' }
export const proxy = { enable: false, host: '', port: '', envProxy: null }