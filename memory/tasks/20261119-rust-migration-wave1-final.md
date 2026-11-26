# Rust全量迁移 Wave1 最终完成（2026-11-19）

## 做完（不需要YG确定的全部完成）
- 6个单元全部迁完并wire进front door：
  unit-001 kugou_server(HTTP,135测试) / unit-002 normalize+similarity / unit-003 pick_best / unit-004 candidate_pool(recordingId/variant/score/qualityRank) / unit-005 probe+fail分类 / unit-006 lyric_timeline。
- 每单元：Dart自包含脚本录ground truth → Rust port → 严格diff逐字节一致 → 带kill switch(RUST_ANYTHING_UNIT_*=original)接入front door CLI。
- 迁移单元测试11个全过；unit-001 135 passed；front door所有子命令实测通过；门禁4门全绿。

## 逐字节标准持续抓到的真实差异（都修在port）
- İ小写、double.toString(unit-002)；probe状态优先于content-type(unit-005)；Dart List<Object>推断需强转、Rust i64 Copy不解引用/String需引用(工具层)。

## 剩余需YG确定（未动）
- UI层318文件：Rust GUI方案(egui/iced/Android原生View)。
- 平台依赖服务(audio/media_store/蓝牙歌词等)：需Android原生实现方案。
- JS内核资产(lin-shim/musicsdk)：rust-anything analyze标ready但迁Rust违反内核零改动共识(铁律8/产品定位)。
- cutover策略(最终切换/保留原App)。

## 状态
Wave1(纯逻辑单元)全部完成。MAP.md/replay-final.md/DECISIONS.md/app-cases齐备。本轮改动未commit。