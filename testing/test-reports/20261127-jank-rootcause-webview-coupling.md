# 卡顿根因诊断：耦合层常驻 WebView 内核（2026-11-27）

## 用户的决定性观察
- 我们的 Flutter 版：卡
- Rust 逻辑测试版（UI 100% 还原、逻辑走 Rust）：同样卡
- 上游开源 md3Music：流畅
- 结论：卡不在 UI、不在 Dart/Rust 逻辑差异，在我们耦合上游时引入的层。

## 证据链
1. 冷启动即拉起 WebView：清进程后启动，logcat 立即出现 [LinRuntime] ready / page finished / [LinBoot] 加载2源。用户什么都没点，WebView 内核已在后台跑。
2. 常驻资源：1 个 WebView；9 个 chromium 线程（Chrome_IOThread/RenderThread/VizWebView/Chrome_InProcGpu/CookieMonster×2 等）；Native Heap 74MB；Graphics 62MB；TOTAL PSS 644MB。
3. 架构差异：上游 md3Music 0 处洛林耦合、无 WebView；我们为跑第三方音源脚本，用 headless WebViewController（lib/services/lin/lin_runtime.dart:39）常驻一个完整 Chromium 实例。
4. 非持续满载：app CPU 仅 0.9%、778% idle、SurfaceFlinger ~8.3ms/帧 → 不是 CPU 密集计算，是 WebView 渲染管线与 Flutter UI 争抢帧预算导致的间歇 jank（与用户'明显卡顿'体感一致）。
5. 30 秒空闲 0 条耦合层日志、50 次快速交互未触发 ANR → 不是后台任务或硬阻塞，是常驻 WebView 的结构性开销。

## 根因
为在 Flutter App 内运行落雪 user_api 脚本，耦合层嵌入了完整 Chromium（WebView）作为 JS 运行时。该实例在冷启动即加载（bootstrap loadScript → ensureReady → 600KB bundle），并全程常驻，其渲染/合成线程与 Flutter UI 竞争帧预算。这是上游 md3Music 不存在的额外层。

## 修复方向（按代价排序，需评估可行性）
A. 延迟初始化：bootstrap 不再冷启动 loadScript，首次真正需要洛林操作（搜索洛林/播放洛林歌）时才 ensureReady。代价：冷启动洛林条目首点会等 WebView 初始化（与 T-086 冷启动就绪修复冲突，需权衡）。
B. 轻量 JS 引擎替代 WebView（QuickJS/Hermes）：去掉 Chromium 常驻。代价：ADR-036 曾因兼容问题从 QuickJS 改 WebView，回退风险高；out-of-scope 当前。
C. 降低 WebView 竞争：限制其线程优先级/禁用不必要合成。代价：webview_flutter controller 无 headless/no-render 选项，需原生改造。
D. 接受现状：WebView 是音源生态的必要代价，卡顿为已知 trade-off。

## 测量工具受限说明（本机非 root）
- gfxinfo 对此 flavor 恒返回 0 帧；Perfetto ftrace 需 root；ANR 文件 /data/anr 不可读；/proc task stat 被权限挡。真机量化到此为止，结论基于冷启动日志+线程/内存快照+用户体感。

## 附带发现
- 尝试构建上游 md3Music 基线做 A/B 对照失败：上游 AGP 9.0.1 < Flutter 3.50 要求的 9.1.1、Gradle 版本、sqlite3 3.9.2 native asset 下载超时（GitHub 国内不可达）——均为上游工程过旧+国内网络，与卡顿根因无关，不再死磕。