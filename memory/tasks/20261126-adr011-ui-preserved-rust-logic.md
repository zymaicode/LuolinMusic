# ADR-011 — UI零改动 + Rust逻辑全量迁移（2026-11-26）

## 背景（YG的关键指正）
若Rust测试版抛弃优美UI，卡顿消失只因没了UI，测试无意义。必须UI/交互100%还原才公平。Kotlin重写318 widget无法100%还原。

## 决策与实施
- ADR-011 supersede ADR-007/010 的Kotlin重写路径：改在Flutter UI零改动前提下迁Rust逻辑+FRB连接。
- flutter-ui-preserved/：从md3Music原样复制UI工程。583/585 dart文件md5一致，仅2处改动：main.dart(+2行FRB初始化)、song_match_provider.dart(normalizeForMatch/bigramSimilarity调rust_api+useRustLogic kill switch)。
- FRB integrate+codegen成功：rust/ crate暴露8个已迁单元(similarity返f64原生)，Dart绑定lib/src/rust生成。
- Rust .so 编译成功（cargo-ndk arm64 + FRB crate）。lib/ analyze 0 error。
- 性能对比instrumentation: test/rust_vs_dart_benchmark.dart（kill switch A/B）。
- gitignore排除可再生目录(lib/assets/android/test/third_party原工程已有)，REGENERATE.md说明再生；只入库2处改动dart+FRB产物。

## 诚实边界
- 完整APK打包未成：此Windows环境Flutter大工程首次debug构建(Dart AOT+全插件dex)超15分钟,进程活跃非死锁,属环境构建性能限制。同UI的独立POC APK此前已真机验证Kotlin/Flutter→JNI→Rust链路。
- 逻辑替换目前2个高频函数（normalizeForMatch/bigramSimilarity），其余单元已备好待逐步切换。

## 交付
commit 89acc57已push origin/main。门禁4门全绿。

## 踩坑
- FRB integrate默认会把main.dart注释掉换成demo——必须用--no-write-lib或事后恢复原main.dart再手动加2行初始化。
- RustLib.init()是静态方法，不是RustLib.instance.init()。
- cargokit在Windows/国内环境构建4 ABI卡住；prebuilt .so + 禁用dependsOn可绕过(但完整Flutter构建仍慢)。
- 文件被卡住的pwsh的Tee-Object锁住会导致后续构建输出丢失——构建前taskkill残留dart/java进程。