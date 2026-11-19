# 治理层持久化+系统歌单+账号模型（T-095/T-052/T-037，2026-11-17）

## T-095 存活等级 SQLite 持久化
- 新建 LinGovernanceDb（lib/data/db/，lin_governance.db，schema v1）：alive_level表(song_id/level/updated_at)，单向升级+高版本拒绝(TRD §30.2)。复用 ensureDbFactory。
- bootstrap 冷启 loadInto(状态机.restore) + 订阅状态机事件驱动 saveLevel。
- 状态机加 restore()（恢复不发事件）。只持久化 alive_level；候选池/健康度可重建不入库(TRD §6)。

## T-052 "我喜欢"系统歌单（重点是 R-1 红线修复）
- **发现并修复真红线bug**：原 toggleFavorite 对洛林条目也调酷狗 addPlaylistTracks——洛林歌无合法fileId，硬塞污染云歌单，违反 R-1。
- 修法：洛林条目(sourceTag!=null)红心只存本地 sys:favorite(LocalPlaylistRepository.addSysFavorite/removeSysFavorite，完整快照)；**绝不调云写接口**。酷狗成员仍走云端原生收藏。
- loadFavorites 合并洛林本地收藏ID(重启红心仍亮)。
- **真机铁证**：点洛林条目收藏→酷狗云写接口(addPlaylistTracks/tracks/add)调用0次；红心实心蓝、菜单变"取消收藏"。

## T-037 账号模型（洛林侧）
- 关键认知：PRD §4.8 明确"落雪成员是设备资产不随账号走"——本地混合歌单本就跨账号共享，**不需要按账号隔离**，天然不写云。
- 切账号(switchAccount)加 LocalPlaylistRepository.invalidateCache() 防红心态残留。
- 云端账号缓存隔离(kugou_provider)本就完善，未动。

## 验证
- flutter analyze 0 error；APK构建安装成功；真机红心红点与云写0次验证通过。

## 未完成（如实记录）
- **T-030/T-031 智能歌单导入本轮未落地**：调研了落雪 songList 解析层(tx/kg等有getListDetail+regExps.listDetailLink，bundle里有30处)，但完整链路(跟跳短链+平台识别+拉曲目+匹配酷狗+UI向导)工作量独立且大，留下一轮。已建ARD任务定义。

## 下一步
智能导入(T-030解析层+T-031向导)是 v0.3.0 差异化能力的第一块；或先补存活等级持久化真机复测(重启后等级不丢)。