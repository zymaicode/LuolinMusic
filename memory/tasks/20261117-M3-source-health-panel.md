# M3 v0.1.0 功能收尾：健康度修正 + F-015 面板（2026-11-17）

## T-088 健康度修正
- 问题：resolve 拿到 URL 就 recordOk，helloworld 因此虚高 88%（拿 URL 但链接 ServerTimeout，播不出声）。
- 修复：新建 LinUrlProbe（package:http，Range bytes=0-1023 GET，校验 200/206 + audio/*/video/*/octet-stream，超时5s可传剩余预算），resolve 拿到 URL 后必须先探测通过才 recordOk，失败按 NET 记 fail 并继续下一候选源。
- 真机验证：xinghai 首次探测遇获取服务器令牌失败→健康度如实记 0%（修正生效），重试成功；不再虚高霸位。

## T-024 F-015 全源可用性面板
- 独立页 /lin_source_health（lin_source_health_page.dart），音源管理页关于音源区上方加入口卡片。
- 只读 ListView：每源显示 名称/支持平台/健康度(kg)/熔断态/实测结果。右上刷新用样本歌曲（晴天 kg hash）逐源 resolve 实测（resolve 内含探测，走到即真可用）。
- 保持 F-015 约束：只读、不修改/合并成员。探测用户主动触发，并发受控。
- 真机验证：两源显示正常，刷新后实测 OK（xinglan 148ms / xinghai 1756ms）。

## 文档先行
TRD 7.5/7.6、PRD F-015、ARD T-088/T-024/M3 已回写。

## 状态
v0.1.0 功能三件套（双源并列搜索 + 逐条取链 + 全源面板）全部完成。M3 里程碑功能层面完成。
下一阶段：PRD 10.1 量化验收矩阵（200 首五类样本，M1/M1b/M2a/M3/M4/M5），结论写 testing/test-reports/。

## 小已知问题（不影响功能）
面板健康度数字是打开时快照，刷新探测中重试会改变实际健康度，但卡片要下次进入才更新显示——纯显示时序，非逻辑错误。