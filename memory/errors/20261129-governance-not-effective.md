# 音源治理系统'没怎么生效'根因与修复（2026-11-29）

## YG反馈
音源治理系统没怎么生效。

## 真机证据（logcat）
- [LinGov] 载入存活等级 86 条（持久化正常）
- [LinBoot] 巡检待验证源 2 个 → xinghai2 失败 / fish OK
- 关键异常日志：`探活 ... 无URL(样本歌曲问题,不计健康度)` / `探测失败(样本问题,不计健康度)`

## 两个断点
1. **探活失败完全不记健康度**（luolin_source_service.probeSource）：304/307/309行的失败分支都只 return false，注释'不计健康度'，既不 recordFail 也不更新 lastFailAt。结果 needsRevalidation 永远 true（totalOk==0或lastOkAt超24h）、面板数据永远不变——用户体感'治理没生效'。这违反 TRD §7.5'探测失败按NET记recordFail'。
2. **巡检只冷启动跑一次**：bootstrap 只有 _revalidate(delayed:true) 一次，无周期定时器。源恢复/失效后健康度长期不更新，直到下次冷启动。违反 TRD §7.2 P3'歌单定期巡检、空闲限速'。

## 修复
1. probeSource 重写为多样本策略：搜3条逐条试取链+Range探测，任一通过即 recordOk 返回true（避免单样本偶发失败误熔断可用源）；全部失败才 h.recordFail()（按NET，对齐TRD）。
2. bootstrap 加 Timer.periodic 周期巡检（15分钟），复用 _revalidate，洛林源关闭时跳过。
3. 加3条健康度单测（lin_source_health_test.dart）：失败3次熔断、从未成功待验证、成功清除熔断。全过。

## 验证
两项目analyze 0 error、单测3/3、APK构建装机、真机日志确认'周期巡检已启动：每15分钟'+'载入存活等级86条'、无崩溃。同步Rust载体。