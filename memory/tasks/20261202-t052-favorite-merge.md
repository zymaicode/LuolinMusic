# T-052「我喜欢」详情页合并显示补完（2026-12-02）

## 背景
审计 ARD 发现 T-052 标为已完成（2026-11-17 红心本地化），但 PRD §4.11 明确要求「UI **合并显示**，每条标注来源」，实际缺失。

## 缺口
`PlaylistPage(id=sys:favorite)` 只走 `PlaylistSongsLoader`（云端接口），云端不会返回洛林成员 → 「我喜欢」页看不到洛林收藏的歌，只有本地 `sys:favorite` 容器里存着。

## 实现（`lib/modules/playlist/playlist_page.dart`）
1. 新增 `List<Song> _linFavSongs` 字段，仅 `widget.isDefaultFavorite` 时填充。
2. **在云端加载之前**读 `sysFavoriteLinSongs()`——断网/未登录导致云加载失败时，洛林成员照样显示（R-5 不因源失效丢数据）。
3. `_rebuildDisplaySongs()` 基表改为 `[..._linFavSongs, ..._songs]`（洛林前置），搜索/排序都在合并基表上做，`baseOrder` 同步改。
4. 计数 `· N 首` 改为 `_songs.length + _linFavSongs.length`。
5. 监听 `FavoritesProvider`：页内取消红心后 `_reloadLinFavorites()` 立即刷新。

## 真机暴露并修复的 3 处一致性问题
| 现象 | 原因 | 修法 |
|---|---|---|
| 顶部红条「加载失败，请检查手机网络」但下面明明有歌 | 未登录→云加载失败→`_error` 已置位 | `_error != null && _displaySongs.isEmpty` 才显示横幅 |
| 歌单头显示「· 0 首」 | 计数只算 `_songs` | 加 `_linFavSongs.length` |
| 列表下方同时出现「暂无缓存的歌曲」空态 | 空态判 `_songs.isEmpty` | 改判 `_displaySongs.isEmpty` |

## 验证
- 单测 `test/data/sys_favorite_playlist_test.dart` 6 条全过：酷狗成员不入本地容器、自动建 `sys:favorite`（name=我喜欢/isLocal）、同 id+sourceTag 去重、同曲异源各存一条（R35）、移出只删该成员（R-5）、完整快照含 `linMusicInfo` 持久化。
- 真机：洛林源搜索→收藏洛林歌→收藏页「我喜欢 1 首」→详情页显示「晴天 [洛林·KG] 周杰伦-叶惠美」且红心实心。

## 第 2 轮真机验证发现的隐藏 bug（缓存键）
修完上表 3 项后，红色横幅与空态都消失了，但歌单头仍显示「· 0 首」——查找发现头部是**手工缓存组件**：
`_buildCachedFlexibleSpace()` 仅在 `name/artwork/creator/_cachedFsSongCount/...` 变化时重建，
而缓存键用的是 `_songs.length`，渲染文本却已改成 `_songs.length + _linFavSongs.length`。
`_songs` 恒为 0（云端空）→ 键不变 → 头部永远返回旧实例（内含「0 首」）。
修法：缓存键与渲染表达式必须用**同一个合成值** `_songs.length + _linFavSongs.length`。

**通用教训**：凡是手写 `if (cached != null && keyUnchanged) return cached` 的组件，
新增任何参与渲染的输入（尤其是来自其它数据源的条数），都必须**同步加进缓存键**；
否则表现为「数据对了、界面不刷新」，且 analyze/单测都发现不了。

## 真机点击方法沉淀
`adb shell input tap` 的字面坐标与 `uiautomator dump` 的 `bounds` **存在系统性偏移**（本次 dump 比渲染低约 30px）。
可靠做法：先用 dump 取 `content-desc` + `bounds`，**直接按 dump 坐标点**（本次 (949,647) 命中「更多」、(540,630) 命中歌单卡片）；按截图目测坐标会失败。