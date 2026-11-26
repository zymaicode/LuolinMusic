# MAP — 安卓端 Rust 全量迁移

目标：消灭 Flutter 的纯 Rust App（ADR-002）。等价：逐字节一致（ADR-003）。
索引：ADR 见 DECISIONS.md；术语见 GLOSSARY.md。

## Units
| id | 单元 | 状态 | gate | replay |
|---|---|---|---|---|
| unit-001 | kugou_api_server（已有Rust lib + FFI + HTTP） | **done** 2026-11-19 | ✅ 135 passed | ✅ front door replay 通过（PORT分配/404/CORS）|
| unit-002 | SongMatchProvider 纯函数（normalizeForMatch/bigramSimilarity） | **done** 2026-11-19 | ✅ 18/18 cases 逐字节一致 | ✅ wired + kill switch |
| unit-004 | CandidatePool 纯函数（recordingId/variantOf/score/qualityRank） | **done** 2026-11-19 | ✅ 14 cases 逐字节一致 | ✅ wired |
| unit-005 | LinUrlProbe.classify + fail_classify | **done** 2026-11-19 | ✅ 16 cases 逐字节一致 | ✅ wired |
| unit-006 | lyric_timeline（display/seek position） | **done** 2026-11-19 | ✅ 10 cases 逐字节一致 | ✅ wired |
| unit-003 | pickBestCandidate 核心评分 | **done** 2026-11-19 | ✅ 4 groups 逐字节一致 | ✅ wired |
| UI | Flutter widget 树（modules/widgets 318 文件） | open（Wave3 用 Kotlin 原生 View 重写，ADR-007） | — | — |

## Open questions（已定，见 ADR-007/008/009）
- ✅ UI 终点：Android 原生 View + Rust core（非 egui/iced）。
- ✅ JS 内核资产：不动。
- ✅ cutover：双跑 + kill switch。
- 剩余：UI 层 318 文件的 Kotlin 重写节奏（Wave3）。

## Out of scope（当前）
- Windows/EchoMusic（用户暂缓）。

## Wave2 — Android 原生 View + Rust JNI（ADR-007）
| 项 | 状态 | 证据 |
|---|---|---|
| Rust core JNI crate (rust/core) | **done** | 7 JNI 函数导出，cargo test OK |
| Android .so 交叉编译 | **done** | libluolin_core.so arm64 ~2.7MB，llvm-nm 验证 7 符号 |
| Android 原生 View POC (android-poc) | **done** | LuolinCore.kt(JNI声明)+MainActivity(原生View展示6单元)+Gradle配置 |
| Kotlin→JNI→Rust APK 编译 | **done** | APK 3.9MB，含 lib/arm64-v8a/libluolin_core.so + LuolinCore 类，BUILD SUCCESSFUL |
| 真机装机串测 | **done** 2026-11-26 | APK装机成功、无JNI崩溃；发现tab显示Rust算的归一化+相似度(晴天live→0.333...)，洛林音源tab显示档位2/3/4+BadStatus，均与Dart ground truth一致 |
| Wave3a 导航壳+首批页面 | **done** | 6主tab Kotlin原生导航壳；发现页经JNI调Rust(normalize/similarity)、洛林音源页调(qualityRank/probe)；APK BUILD SUCCESSFUL |

| Wave3b 列表类页面 | **done** | 真实本地音乐页(MediaStore 476首+Rust归一化/文件大小)+真实搜索页(TextWatcher+Rust评分)+15页面骨架；真机验证✓ |
| Wave3c 治理类页面 | **done** | User/Settings/LinHealth页；真机我的tab验证qualityRank✓ |
| Wave3d 播放页 | **骨架done** | PlayerPage/LyricsPage骨架，完整黑胶/歌词/手势待逐项迁 |
| Wave3e 其余页面 | **done** | Mcp/Recognition/Scene/Update页骨架，走RustListView |

| unit-007 | 音质标签/文件大小/歌词行二分 | **done** 2026-11-26 | ✅ Dart逐字节一致 | ✅ 9 JNI函数之一 |


## ADR-011 实施状态（2026-11-26）
- ✅ Flutter UI 工程原样复制到 `flutter-ui-preserved/`（lib 585 dart + assets + android + third_party），584/585 md5 一致，仅 main.dart 加 2 行 FRB 初始化。
- ✅ FRB integrate + codegen 成功：rust/ crate 暴露 8 个已迁单元，Dart 绑定生成（lib/src/rust）。
- ✅ Rust .so 编译成功（cargo-ndk arm64 + cargokit 4 ABI 启动）。
- ✅ 逻辑切 Rust：SongMatchProvider.normalizeForMatch + bigramSimilarity 改调 rust_api，带 useRustLogic kill switch 双跑。
- ✅ lib/ analyze 0 error；性能对比 instrumentation 已写（test/rust_vs_dart_benchmark.dart）。
- ⏳ 完整 APK 打包：此 Windows 环境 Flutter 大工程首次 debug 构建（Dart AOT + 全插件 dex）超过 15 分钟未完成，进程活跃非死锁，属环境构建性能限制。此前同一 UI 的独立 POC APK 已真机验证链路。
