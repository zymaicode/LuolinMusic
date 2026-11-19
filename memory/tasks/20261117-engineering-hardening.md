# 工程加固轮（文档/健壮性/测试/门禁，2026-11-17）

## 目标
YG 要求：基础巩固、更新五项文档、整体优化、删冗余、提升健壮性/稳定性/工程性、查漏补缺、加大测试、提高验收门禁。

## 做了什么
1. **五项文档更新到最新实况**：PRD/TRD v2→v3（工程加固版）；CLAUDE §8 状态更新(工程加固轮完成)；AGENT 新增 §14 验收门禁；ARD 变更日志。
2. **健壮性修复（查漏补缺）**：
   - probeSource 探活失败不再 recordFail——固定样本(晴天)失败可能是样本问题，不该污染真实取链健康度/误触熔断。只记成功。
   - 候选池加数据生命周期(TRD §19)：24h TTL、每Recording≤12、全池≤500、prune()淘汰；add()时规模触发清理。防止搜索越多内存越涨。
3. **清理冗余**：删除空骨架 source-matrix.mjs(T-007时代未接入，已被acceptance-matrix.mjs取代)，留备份。
4. **加大测试量**：洛林模块从仅状态机5测 → 18测全绿：
   - 状态机 +2(C恢复路径/L3绑定)=7测；候选池新建5测(评分/时长否决/variant隔离/bestOf/prune)；probe新建6测(抽出classify纯函数)。
5. **提高验收门禁**：AGENT §14 五道门(静态0error/单测全绿/红线R-1/构建/真机)；toolchain/scripts/gate-check.ps1 一键跑4门(纯ASCII无硬编码本机路径，flutter从PATH/FLUTTER_HOME解析)。当前4门全绿。

## 验证
- 全量 `flutter analyze lib/` 0 error(331 issues均既有info/warning)；18个洛林单测 All tests passed；gate-check.ps1 ALL GATES PASSED。

## 教训
- PowerShell 脚本用纯ASCII，中文在GBK环境下会破坏引号解析；沙箱进程env从空开始，flutter需要FLUTTER_HOME+LOCALAPPDATA+PUB_CACHE+PROGRAMFILES显式传入。
- 探活用固定样本的本质缺陷：样本失败≠源故障。健康度应只由真实用户取链的探测结果驱动(内容级T-088)，巡检只做'证明可用'(记OK)不做'证明不可用'。
- 内存池也要数据生命周期——TRD §19说的SQLite清理针对持久化，但候选池这种内存结构同样会无限涨，需TTL+上限。

## 下一步
v0.3.0 智能导入(T-030解析层+T-031匹配向导)。工程门禁已就位，后续改动都过gate-check.ps1。