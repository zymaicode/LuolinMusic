# 卡顿根因：耦合层常驻 WebView 内核（2026-11-27）

## 结论
卡不在UI/Dart-Rust逻辑（用户实测两版都卡），在我们耦合上游引入的 headless WebView 洛林内核。冷启动即拉起完整Chromium常驻(9线程/74MB native/644MB PSS)，与Flutter UI争抢帧预算导致间歇jank。上游md3Music无此层故流畅。

## 证据
- 冷启动logcat: [LinRuntime] ready/page finished + [LinBoot]加载2源（用户未操作即启动WebView）。
- meminfo: WebViews 1, Native Heap 74MB, Graphics 62MB, TOTAL PSS 644MB, chromium线程9个。
- app CPU 0.9%/778%idle、SF ~8.3ms/帧 → 非满载，是资源竞争jank。
- 30s空闲0耦合日志、50次交互无ANR → 非后台任务/硬阻塞。
- lin_runtime.dart:39 WebViewController() headless无UI widget。

## 修复方向（未实施，需评估）
A延迟初始化(与T-086冷启动就绪冲突) B轻量JS引擎替代(ADR-036曾回退,风险高) C降WebView线程优先级(需原生改造) D接受trade-off。

## 工具受限
非root: gfxinfo 0帧/perfetto ftrace需root/ANR不可读/proc stat被挡。
详见 testing/test-reports/20261127-jank-rootcause-webview-coupling.md