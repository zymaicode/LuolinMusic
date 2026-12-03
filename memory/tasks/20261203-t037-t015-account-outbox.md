# T-037 账号归属 + T-015 outbox（2026-12-03）

## T-037 数据归属
设计关键：**迁移安全性优先**。TRD 要求「其他账号歌单默认隐藏」，但老数据没有 `ownerAccount`。
若一律按账号过滤，登录用户升级后会发现本地歌单全消失 —— 这是最危险的回归。
因此语义定为：`local:guest` = **设备资产，任何账号可见**；`kg:<uid>` 才按账号隔离。

实现要点：
- `Playlist.ownerAccount`（默认 guest，fromJson 缺省 guest）；
- **`_fullList()` vs `loadAll()` 分离**：内部增删改一律基于完整表，只有 UI 读过滤视图。
  这是「不丢他人歌单」的唯一保证 —— 若内部也用过滤视图，B 账号一次 rename 就会把 A 的歌单写丢。
- 切账号：`FavoriteListsCache.clearAll()` 清云快照（TRD §18.2-5）；
- `adopt(id)` 接管：只改归属不动成员。

## T-015 outbox
接入点就是代码里原有的注释：`favorites_provider.dart:386` 写着「可后续扩展为待同步队列」。
- 收藏 add 失败 / 取消收藏 delete 异常 → 入队，且**本地照常生效**（local-first）；
- 折叠：add 与 remove 都未真正生效时互相抵消（避免云端先加后删）；同向重复入队幂等；
- 退避 1s/5s/30s/5m/30m，上限 6 次；403 直接永久失败；AUTH/RISK 暂停整个队列；
- 按账号隔离，`CloudOutboxRunner` 只消费当前账号，且未登录时跳过（避免无意义失败计数）；
- UI：我的收藏页顶部待处理/失败条数 + 重试按钮。

## 未做（诚实标注）
- 酷狗成员切账号后灰化 + 「需登录账号X」标签（需 UI 层按成员级 account_hint 标注）；
- verify-before-retry（重试前 GET 校验）；当前靠同向去重+折叠控制重复写入风险；
- 双端同步 account_id（F-010 未启动）。

## 验证
两项目 analyze 0 error；新增单测 19 条（归属 7 + outbox 12）全过；门禁 4 门全绿；APK 装机无崩溃。