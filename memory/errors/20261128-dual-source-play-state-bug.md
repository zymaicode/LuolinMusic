# Bug：双源同曲同时显示播放状态（2026-11-28 已修）

## 现象（YG实测）
搜索晴天→选洛林源周杰伦版播放→播放页正常显示洛林歌，但搜索结果里酷狗概念版自身的同曲（同歌名/歌手/时长）也显示"正在播放"。

## 根因
UI播放态判定用 provider.currentSong?.id == song.id（song_list_item.dart:727 + player_controller.dart:85）。洛林歌曲 id=raw['hash']，酷狗歌曲 id=hash——两源同曲若有相同hash,id相同→两条都判为当前播放。这违反R35"同曲两源都有就显示两条独立条目"的语义。

## 修复
1. Song加 isSameIdentity(other)：id + sourceTag 都相同才算同一条（注意与CandidatePool.sameRecording语义不同——后者是同曲不同源归同一实体）。
2. 两处UI播放态改用 isSameIdentity，酷狗(null tag)与洛林(lin:kg:kg)即使id相同也不再同时亮播放态。
3. 3条回归单测(song_identity_test.dart)：同id同来源=true、同id不同来源=false、不同id=false。全过。

## 未改（分析过）
player_provider内部10处id比较是播放请求代次校验(操作_currentSong对象本身),非遍历列表,用id安全;且有_isPlaybackRequestCurrent保护。

## 验证
analyze 0 error、3单测全过、APK构建成功装机无崩溃。真机搜索交互手感需YG确认。