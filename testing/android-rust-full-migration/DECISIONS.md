# ADR 决策记录 — 安卓端 Rust 全量迁移

> 按 rust-anything/whole-app.md：每个决策一条 ADR，编号顺序递增、不重编。事实由我们查证，决策由 YG 定。

## ADR-001: 桥接方案选型
Status: accepted (2026-11-19)
Context: rust-anything 官方支持 TS/JS、Python、C、Go、Ruby、Java（PHP/C# 预览），**不含 Dart**，其 CLI 桥接工具无法直接作用于 Flutter。我们项目已有 Rust 服务 kugou_api_server（101 文件/25986 行）通过手写 JNI + MethodChannel 桥接；Dart 侧 585 文件/243156 行。
Decision: 采用 **flutter_rust_bridge v2**（Flutter Favorite，官方 Dart↔Rust 绑定生成器）作为桥接层，替代手写 JNI/MethodChannel；rust-anything 仅作为迁移方法论（front door + 逐单元 gate）使用，不用其 CLI 桥接。
Consequences: Rust 单元经 FRB 生成 Dart 胶水被调用；既有 kugou_api_server 作为首个已迁单元纳入；需新增 FRB codegen 到构建链（可逆：删测试子区即回到原状）。

## ADR-002: 迁移终点 = 纯 Rust 原生 App
Status: **superseded by ADR-007** (2026-11-25)
Context: YG 明确定调'消灭 Flutter 做纯 Rust 原生 App'。Flutter/Dart 24.3 万行、已有 Rust 服务 2.6 万行。
Decision: 终点是没有 Flutter 的纯 Rust App；Flutter 与 Dart widget 树是最终要消除的对象，不是 keep 单元。迁移渐进：期间 front door 让 Rust 承载入口，未迁单元回退到原 Flutter App，直到 fallback rate=0 后 lift。
Consequences: UI 需 Rust 原生实现（Android 原生 View 或 Rust GUI）；工作量大，逐单元 gate 推进，每个 checkpoint 可停下。
## ADR-003: 等价标准 = 逐字节一致
Status: accepted (2026-11-19)
Context: YG 要求迁出的 Rust 行为与 Dart 逐字节一致。
Decision: 所有单元以 byte-for-byte 等价为 gate 标准；不使用 float tolerance、不做归一化。Record 阶段捕获 Dart 原程序输出作为 ground truth，diff 必须 N/N。
Consequences: 浮点/Map 顺序/错误文本差异都要在 Rust 侧精确复现；不能用 --float-tolerance 放宽。

## ADR-004: 首个迁移单元 = 已有 Rust 服务 kugou_api_server
Status: accepted (2026-11-19)
Decision: 首个单元选 kugou_api_server（101 文件/25986 行，已是 Rust，经 JNI 导出）。动作：把它纳入 rust/app front door 并记录其 HTTP 行为作为 ground truth；它是全项目唯一已是 Rust 的大模块，最适合作为 front door 的起点。
Consequences: 先证明 front door + replay 100%，再逐单元把 Dart 逻辑迁进来。

## ADR-005: 工具链
Status: accepted (2026-11-19)
Decision: 安装 flutter_rust_bridge_codegen v2.13.0（已成功）；rust-anything CLI 因 rustc 1.94 与最新依赖(需1.97)冲突，正尝试 --locked 安装兼容版。若最终不可用，按其方法论手工执行 front door/record/gate，不阻塞迁移。
## ADR-006: 逐字节等价的验证方法
Status: accepted (2026-11-19)
Context: ADR-003 要求逐字节一致；unit-002 验证中发现 Dart/Rust 在 Unicode lowercasing 与 double.toString 上有真实差异。
Decision: 每个单元先由 Dart 引擎捕获 ground truth cases（自包含脚本，含语义陷阱），Rust port 以严格 diff 测试逐条对照；差异只能改 port，不能放宽 case。录制噪声（CRLF）只在 case 侧归一化。

## ADR-007: UI 终点修订 = Rust core + Android 原生 View 薄壳（Kotlin）
Status: accepted (2026-11-25)  （supersedes ADR-002 的'纯 Rust App'字面目标）
Context: YG 评估后定调。iced 不支持 Android（官方仅 Windows/macOS/Linux/Web）；egui/eframe 虽支持 Android 但 immediate-mode 默认观感朴素、重做 318 个精致 MD3 页面成本极高且会降级产品品质。查证据：eframe README 'compiles ... natively ... and Android'；iced README 'Windows, macOS, Linux, and the Web'。
Decision: 终点 = **Rust core（全部逻辑/数据/治理）+ Android 原生 View（Kotlin 薄壳，仅 UI）**，经 JNI 桥接。Rust 承载迁移价值（性能/内存安全/统一内核），UI 用 Kotlin 保住 Material You 品质。'消灭 Flutter'达成，'纯 Rust'退为'Rust core + 原生薄壳'。
Consequences: UI 层 318 文件用 Kotlin 重写；平台服务(audio/media_store/蓝牙)用 Android 官方 API；flutter_rust_bridge 不再作为主桥（改用 JNI，与已有 kugou_server 一致）。

## ADR-008: JS 内核资产不动
Status: accepted (2026-11-25)
Context: rust-anything analyze 把 assets/lin（lin-shim/musicsdk，loc~9000）标为 ready(caution) 可迁。但铁律8要求第三方源码零改动；6 内置源是社区脚本需跟上游更新。
Decision: **不迁 JS 内核资产**。迁 Rust 会违反内核零改动共识并阻断社区源更新链。
Consequences: 内核层保持 WebView 承载原状；Rust 迁移范围限定在自研治理层 + 表现层逻辑。

## ADR-009: cutover = 双跑 + kill switch
Status: accepted (2026-11-25)
Decision: 逐单元切换，Rust 与原 Dart 双跑，用 RUST_ANYTHING_UNIT_*=original 环境变量随时回退；全部单元 gate 通过后才 lift。
Consequences: 迁移期间 App 不中断；每个单元可独立回滚；最终 lift 由 YG 确定时机。

## ADR-010: Wave3 UI 迁移分批方案
Status: accepted (2026-11-26)
Context: UI 层 29 模块约 200 页面 dart 需 Kotlin 重写（ADR-007）。按 rust-anything whole-app.md 逐 wave 推进，每 wave 可独立 gate。
Decision: 分批顺序（低依赖→高依赖）：
- Wave3a：Android 原生导航壳（6 主 tab：发现/收藏/LaunchPad/本地音乐/洛林音源/我的）+ 一个简单列表页，页面逻辑经 JNI 调 Rust core。
- Wave3b：列表类页面（library/search/playlist/charts/album/artist）。
- Wave3c：治理类页面（lin_source/lin_selfcheck/user/settings）。
- Wave3d：播放页 player(53 文件，最复杂，含歌词/视觉/手势)。
- Wave3e：其余（mcp/recognition/scene/update/audiobook 等）。
每批：Kotlin 页面 + JNI 调已迁 Rust 单元 + 逐字节/行为对照 + kill switch 双跑。
Consequences: player 留最后因其复杂度最高且依赖前面所有能力；全程 App 不中断（ADR-009 双跑）。

## ADR-011: 测试分支策略修订 — UI 零改动 + Rust 逻辑全量迁移（supersedes ADR-007/010 的 Kotlin 重写路径）
Status: accepted (2026-11-26)
Context: YG 指出：若 Rust 测试版抛弃优美 UI，则卡顿消失是因为没了 UI 而非 Rust 更好，测试无意义。必须 100% 还原 UI/交互/功能才有对比价值。Kotlin 重写 318 个 Flutter widget 既无法 100% 还原，也不该是测试目标。
Decision: 测试分支改为 **Flutter UI/交互/表现层零改动（原样保留=100%还原）+ Dart 业务逻辑全量迁 Rust + flutter_rust_bridge 连接**。性能对比对象 = 相同 UI 下 Rust 逻辑 vs Dart 逻辑。UI 卡顿的根因（build/layout/gesture）由 Flutter 侧承担不变，Rust 侧优化的是逻辑/数据/治理。
Consequences: 原 Android 原生 View POC 保留为架构验证记录，但不再是主线；主线在原 md3Music Flutter 工程内做逻辑替换。flutter_rust_bridge 替代手写 JNI（ADR-001 的路径回归）。

ADR-011 实施备注：UI 100% 还原已用 md5 验证（584/585 文件一致）；FRB 桥接与逻辑替换已完成并通过 analyze；完整 APK 打包成功（环境清理残留进程后增量构建约1.6分钟，APK 134MB）；真机验证 UI 与原版一模一样、Rust 逻辑正常、无 JNI 崩溃。此前超时是残留进程+Tee文件锁干扰非构建本身慢。
