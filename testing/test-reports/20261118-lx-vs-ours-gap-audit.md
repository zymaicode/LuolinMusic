# 落雪App vs 我们项目：机制性差距审计（2026-11-18）

> 方法：对照 open-source/lx-music-desktop 源码 与 我们实现，找'落雪有、我们缺/弱'的机制（类似已补的自更新）。只列机制性差距，不列已具备的功能。

## 已具备（确认，不是差距）
- 定时停止(71处)、桌面歌词(274处)、不喜欢跳过(29处)、歌词偏移(4处)、代理(102处) —— 宿主md3Music自带或我们已做。
- 缓存URL、in-flight去重、内容级探测、健康度、候选池、保活 —— 我们治理层已有。
- 源自动更新 —— 本轮刚补。

## 机制性差距（按影响排序）

### 【最大】跨音源自动重试（落雪稳定性的核心）
- 落雪: core/music/utils.ts:291-333 handleGetOnlineMusicUrl —— 取链失败→onToggleSource→getOtherSource→musicSdk.findMusic(歌名+歌手+专辑+时长跨源搜同曲)→getOnlineOtherSourceMusicUrl逐个源重试→成功替换,带retryedSource防循环+15s超时+in-flight去重。这是'落雪稳定'的根本机制。
- 我们: 候选池只在失败时提示'另有N个候选',按R-2/R-4**不自动切源**。
- 注意: 落雪findMusic匹配的是**同一首歌的不同平台版本**(name+singer+album+interval),不是Live/翻唱。严格说它的自动切源**不违反R-2的核心意图**(R-2禁的是用Live/翻唱顶替,不是跨平台找同一首)。但'自动替用户决定用哪个源'触及R-4。
- 可选补法(需YG决策): ①保持现状(只提示) ②失败时弹一个明确的'一键切换到XX源'按钮(用户手动确认,不违反R-4) ③仅在同一Recording同variant候选间自动重试(不跨variant,守住R-2)。

### 【中】URL缓存跨会话持久化
- 落雪: getStoreMusicUrl/saveMusicUrl —— 取链URL持久化到store,跨会话复用,失败再刷新。
- 我们: 预取URL只在内存(_playlist的song.url),App重启丢失,洛林直链每次冷启动重取(虽然TTL25min是内存)。
- 影响: 冷启动播放同一首歌要重新取链1.3~4.2s。可补: 洛林URL持久化到LinGovernanceDb,带TTL。

### 【中】findMusic主动同曲发现
- 落雪: musicSdk.findMusic 主动按meta跨源搜同曲,不依赖用户先搜索。
- 我们: 候选池只在用户搜索时被动填充(add两两归池),没搜索过的歌失败时无候选。
- 影响: 播放历史/歌单里的歌失败时,候选池可能是空的。可补: 播放失败时主动findMusic(用linMusicInfo的meta)补候选。

### 【低】请求层错误分类
- 落雪: requestMsg.tooManyRequests(限流)特殊处理——限流时不切源(避免打爆),其它错误才切。
- 我们: LinFailKind有rate限流类,但resolve里没针对限流暂停其它源的抢答。
- 影响: 限流时并发抢答可能加剧封禁。可补: 检测到rate时停止本轮其它源。

## 结论
最值得补的是【跨音源自动重试】,但涉及R-2/R-4红线解读,需YG决策方向。
URL持久化和findMusic主动发现是红线内可直接补的,价值中。