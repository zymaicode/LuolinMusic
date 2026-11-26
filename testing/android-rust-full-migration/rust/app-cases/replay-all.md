# Replay — front door 全单元（2026-11-19 17:xx）

## wire 状态
front door rust/app 接入 5 个单元：unit-001(kugou_server HTTP)、unit-002(normalize/similarity)、unit-004(variant/quality-rank)、unit-005(probe)、unit-006(lyric-pos)。
每个纯函数单元有 kill switch（RUST_ANYTHING_UNIT_*=original）。

## replay 验证（逐字节对照 Dart ground truth）
- normalize 晴天(Live)→晴天live ✅；similarity 晴天/晴天live→0.3333333333333333 ✅
- variant 晴天(Live)→live ✅；quality-rank flac→4 ✅
- probe 200 audio/mpeg→Ok、404→BadStatus ✅（状态优先于content-type）
- lyric-pos 500/1000→0 ✅
- unit-001 front door: PORT分配 + 404/CORS ✅；cargo test 135 passed

## fallback rate
纯函数单元已 wire，Dart 侧调用替换待 FRB 集成（当前 CLI 验证等价；fallback 仍在 Dart 侧，需 cutover）。

## 下一 checkpoint（需 YG 确定）
- Rust GUI 方案（egui / iced / Android 原生 View）—— UI 层 318 文件的终点形态。
- FRB 集成到 Android 工程 + cutover 策略。