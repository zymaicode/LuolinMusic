# 安卓端Rust全量迁移 — 开工（2026-11-19）

## YG定调
终点=消灭Flutter做纯Rust原生App；等价标准=逐字节一致；首单元自行判断；先清理无用产物；要装工具链。

## 前置
- 克隆rust-anything + flutter_rust_bridge到open-source/（只读，被git忽略）；提取skill文档到toolchain/tools/（标注MIT来源）。
- 清理275MB：.dart_tool/node_modules/.cache/临时bak/ui.xml/安装日志。教训：删.dart_tool后必须flutter pub get恢复(Dart包解析依赖它)。
- 工具链：FRB codegen 2.13.0 + rust-anything 1.5.1 + rustc从1.94升级到1.100(升级后Android targets仍在)。rust-anything需rustc≥1.97,旧版不行——升级rustup stable解决。

## 关键事实
- rust-anything CLI的analyze把Flutter项目识别为ts，只扫assets/lin的JS(12文件)，完全忽略585个Dart文件——坐实它不支持Dart。按whole-app.md方法论手工执行record/port/diff/gate，CLI仅用于它能处理的JS资产。
- flutter_rust_bridge补Dart↔Rust桥接缺口(ADR-001)。

## 迁移子区 testing/android-rust-full-migration/
- DECISIONS.md ADR001-006：桥接用FRB；终点纯Rust；逐字节等价；首单元kugou_server；工具链；验证方法。
- MAP.md：unit-001(kugou_server) done、unit-002(SongMatch纯函数) done，UI留最后。
- rust/app：front door(clap解析--serve/port/data-dir，包装kugou_server FFI)。编译通过、实测PORT分配/404/CORS行为符合契约。
- unit-001 gate: cargo test 135 passed(45+19+63+6+2)。
- unit-002(SongMatch normalizeForMatch+bigramSimilarity→Rust)：Dart自包含脚本录18条ground truth(含İ/ß/emoji/全角括号/浮点陷阱)；Rust port严格diff 18/18逐字节一致。

## 逐字节等价的真实差异（都修在port，不放宽case）
1. İ(U+0130): Dart toLowerCase→'i'，Rust→'i'+U+0307。port先做İ→i。
2. double.toString: Dart 1.0→'1.0'，Rust Display→'1'。port加dart_double_to_string。
3. 录制噪声CRLF的\r在case侧归一化(whole-app.md: normalize noise in case, not port)。

## 验证
门禁4门全绿(清理后项目健康)；front door replay通过；unit-002严格diff全过。

## 待续（下一checkpoint）
- unit-002 wire进front door(kill switch RUST_ANYTHING_UNIT_*)。
- 后续单元：candidate_pool评分/LinHealth/CandidatePool等纯逻辑；UI最后(Rust GUI方案egui/iced/Android原生View未定)。
- 未commit(本轮改动含新子区/工具链提取/文档)。