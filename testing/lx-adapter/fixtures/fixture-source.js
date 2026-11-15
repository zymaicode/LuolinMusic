/**
 * @name 洛林测试夹具源
 * @description 仅用于验证 runtime 管道，不提供真实音频
 * @author luolin
 * @version 0.0.1
 * @homepage https://example.invalid/luolin-fixture
 */

lx.send('inited', {
  sources: {
    kg: { type: 'music', actions: ['musicUrl'], qualitys: ['128k', '320k'] },
  },
}).catch((err) => console.error('inited failed', err.message))

lx.on('request', async({ source, action, info }) => {
  if (source !== 'kg') throw new Error('unsupported source: ' + source)
  if (action !== 'musicUrl') throw new Error('unsupported action: ' + action)

  let hash = info && info.hash
  if (!hash) {
    const keyword = [info && info.name, info && info.singer].filter(Boolean).join(' ')
    const body = await new Promise((resolve, reject) => {
      lx.request(
        'http://songsearch.kugou.com/song_search_v2?platform=AndroidFilter&iscorrection=1&keyword=' +
          encodeURIComponent(keyword) + '&hifiquality=0&pagesize=1&PrivilegeFilter=0&page=1',
        { method: 'get' },
        (err, resp, payload) => (err ? reject(err) : resolve(payload))
      )
    })
    hash = body && body.data && body.data.lists && body.data.lists[0] && body.data.lists[0].FileHash
    if (!hash) throw new Error('no hash found')
  }

  return 'https://example.invalid/luolin-fixture/' + hash + '.mp3'
})
