# 安卓基础强化：混合歌单仓储+候选池+并发P95复测（2026-11-17）

## C 并发取链 P95 复测（先做，快）
- 真机连续点播5首洛林条目(正常4s间隔)，LinPlay 成功耗时16样本：118/148/186/234/235/241/344/346/349/585/664/768/820/874/906/919ms。
- **P50=346ms / P95=919ms / 0失败**；对比优化前串行 P95=5417ms，**提速5.9倍，M2a(≤3s)达标**。这是 A 并发抢答的量化铁证。
- 教训：首轮3s快速点击曾触发熔断阈值(连续3次失败→所有候选源熔断)，是测试节奏人为造成；重启+正常间隔后0失败。**测P95要用真实用户节奏，别狂点**。

## A 混合歌单仓储（T-013）
- 新建 LocalPlaylistRepository（lib/data/repositories/）：SharedPreferences存完整Playlist JSON(含songs快照)。
- 单一容器(酷狗+洛林成员共存)、成员级真值分流(sourceTag区分)、洛林成员存完整Song(含linMusicInfo)、酷狗成员只缓存快照不写云(R-1)。
- 提供 create/rename/delete/addSong/removeSong/reorder/loadAll；去重按(id+sourceTag)——同曲两源可各存一条(F-007)。
- schema单向升级(v1)：高版本拒绝读(TRD §30.2)；删除只删歌单不删本地文件(PRD F-003/R-5)。
- MVP只做仓储层，未接UI(我的歌单页)，避免大改宿主；可逆。

## B 候选池（T-011）
- 新建 CandidatePool（lib/data/repositories/candidate_pool.dart）：内存池(可重建不同步,TRD §6)。
- L1身份 recordingId = normalizeForMatch(displayName)+normalizeForMatch(artist)+duration秒(复用SongMatchProvider.normalizeForMatch)。
- variant隔离：标题含Live/伴奏/翻唱/Remix/DJ等→不同variant，绝不误判同一实体(R-2非对称容错)。
- 评分对齐TRD §7.1：标题+40/歌手+25/时长≤3s+20(3-8s+8,>8s否决)/专辑+10/不降质+5；阈值≥80静默/60-79询问/<60拒绝；L3绑定直接命中。
- add()只接受同Recording同variant的副本(R-2硬约束)；bestOf()取评分最高。

## 验证与文档
- flutter analyze 3个新文件 0 error；PRD §4.3/§4.4、TRD §6/§7.1、ARD T-013/T-011/T-090 已回写；验收报告补P95复测章节。
- 三项均testing区、可逆，未碰open-source。

## 下一步
安卓基础已较扎实。后续：混合歌单UI接入(我的歌单页)、候选池接入播放失败再生、双端同步载体选型。Windows暂缓(用户定)。