# 红线漏洞：洛林歌可加入酷狗云端歌单（2026-11-29 已修）

## 发现
继续打磨时审查洛林歌交互，发现 showAddToPlaylistDialog 对任何 song.isOnline 都弹酷狗云歌单列表并调 addSongToPlaylist 写云。洛林歌 isOnline=true → 可写入酷狗云端歌单，违反铁律9/R-1'洛林成员永不写入任何云端结构'。

## 对比
收藏路径早已防护（FavoritesProvider.toggleFavorite 开头对 sourceTag 非空的歌只存本地 sys:favorite，T-052），但'添加到歌单'路径漏了——两条入口不一致。

## 修复（add_to_playlist_dialog.dart 双保险）
1. showAddToPlaylistDialog 入口：song is Song && sourceTag 非空 → toast'洛林歌曲仅支持收藏到本地，不能加入酷狗云端歌单'并 return，不弹云歌单列表。
2. addSongToPlaylist 写入函数：同样拦截（防其他调用方绕过对话框直接调用）。
3. 加 import data/models/song.dart。

## 验证
analyze 0 error、APK构建成功装机无崩溃。同步 Rust 测试载体（常驻规则）。

## 教训
红线防护要在'所有写入口'逐一检查，不能只防主入口。收藏防了但添加到歌单漏了——同类写云操作必须全部覆盖。