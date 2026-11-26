# Rust全量迁移 Wave1 完成（2026-11-19）

## 做完的（不需要YG确定的部分全部完成）
- unit-002 wire进front door：Subcommand(normalize/similarity)+kill switch RUST_ANYTHING_UNIT_SONG_MATCH=original，CLI验证18 cases逐字节。
- unit-004 CandidatePool纯函数(recordingId/variantOf/score/qualityRank)迁Rust：14 cases逐字节一致，已wire(variant/quality-rank子命令)。
- unit-005 LinUrlProbe.classify+fail_classify迁Rust：16 cases逐字节一致(含状态优先于content-type语义)，已wire(probe子命令)。
- unit-006 lyric_timeline(display/seek)迁Rust：10 cases逐字节一致，已wire(lyric-pos子命令)。
- front door汇总5单元，BUILD OK，所有子命令验证通过。
- MAP.md/DECISIONS.md/app-cases(replay-all.md,README.md)更新。

## 验证
- 迁移单元测试10个全过(unit002:4/unit004:3/unit005:2/unit006:1)。
- unit-001 kugou_server cargo test 135 passed。
- 门禁4门全绿。

## 暂缓（需YG确定）
- unit-003 pickBestCandidate：依赖Song/KugouSongDetail复杂类型，需FRB类型映射后做。
- UI层318文件：Rust GUI方案(egui/iced/Android原生View)未定——YG定。
- 平台依赖服务(audio/media_store/蓝牙歌词等)：需Android原生实现——YG定节奏。
- cutover策略：最终切换——YG定。

## 教训
- Dart自包含dump脚本里List字面量推断为List<Object>，需显式List<List<dynamic>>+强转。
- Rust match borrowed struct时i64是Copy不需解引用，String需要引用。
- 逐字节标准持续抓到真实差异(本次：probe状态优先、lyric负数钳制)，都修在port。