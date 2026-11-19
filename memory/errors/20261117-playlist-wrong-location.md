# T-093 修正：混合歌单从音源页移到我的收藏（用户无感，2026-11-17）

## 用户反馈（重要产品判断）
第一版把本地混合歌单做成独立页+音源页入口。YG 纠正：歌单就该在"我的收藏"，那是用户找歌单的心智；音源页是设置心智。且要**用户无感**——混合歌单应和普通歌单无差别。

## 修正方案（4 处小改，不动 God object 主逻辑）
1. favorites_page：import LocalPlaylistRepository，加 _localPlaylists 字段，initState postFrame 里 loadAll()。
2. _createdPlaylists getter 末尾把本地 Playlist 转成 KugouPlaylistBrief 混入(id='local:xxx', listCreateUserid='local:guest')。
3. _isCreated 加 `if (p.id.startsWith('local:')) return true` —— 未登录也显示(洛林无账号)。空状态判断加 _localPlaylists。
4. 点歌单时识别 local: 前缀 → 读 repo songs → 传给 PlaylistPage 的新参数 localSongs。
5. PlaylistPage 加 localSongs 参数：非空则直接用、跳过云端 _fetchSongs。
6. 移除音源页的"本地混合歌单"特殊入口(路由 /local_playlists 保留但无入口)。

## 真机验证（全部通过）
- "我的收藏→歌单→我创建的歌单 1"里出现 TestMix·113首，外观与普通歌单完全一致(灰封面+播放三角+编辑铅笔)，无任何洛林标记。
- 点进去是标准 PlaylistPage(大封面+播放全部/随机播放+113首)，**云端 playlist/tracks 调用=0**(localSongs分支生效)。
- 未登录也能显示使用(洛林无账号)。

## 教训
- **功能放哪个页面 = 用户心智，不是技术便利**。歌单在"我的收藏"、音源在设置——放错页面再正确也是错。做新功能前先问"用户会在哪找它"。
- "用户无感"的实现范式：混入既有列表+复用既有页面+复用既有交互，而不是开独立页加特殊入口。用数据层标记(local: 前缀)区分来源即可，UI 零差异。
- 改 God object(favorites_page 1500+行)用精确 edit 只动接缝点(getter/判断/点击分支)，不重构、不整文件写(AGENT §4.1)。