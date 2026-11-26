# Replay — front door 全单元最终版（2026-11-19）

## 已 wire 的 6 个单元
unit-001 kugou_server(HTTP) / unit-002 normalize+similarity / unit-003 pick_best / unit-004 recordingId+variant+score+qualityRank / unit-005 probe+fail分类 / unit-006 lyric timeline。
每个纯函数单元带 kill switch（RUST_ANYTHING_UNIT_*=original）。

## 验证（全部对照 Dart ground truth 逐字节）
- front door CLI 全部子命令 BUILD OK + 实测通过。
- 迁移单元测试 11 个全过(002:4/003:1/004:3/005:2/006:1)。
- unit-001 cargo test 135 passed。
- 门禁4门全绿。

## 边界（不再做，需 YG 确定）
- UI 层 318 文件：Rust GUI 方案(egui/iced/Android原生View)未定。
- 平台依赖服务(audio/media_store/蓝牙等)：需 Android 原生实现方案。
- JS 内核资产(lin-shim等)：迁Rust会违反内核层零改动共识(铁律8/产品定位)。
- cutover 策略。