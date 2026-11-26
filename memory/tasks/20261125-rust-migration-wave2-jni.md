# Rust迁移Wave2 — Android原生View + Rust JNI（2026-11-25）

## YG决策（本轮确认）
- 终点：Android 原生 View + Rust JNI（Rust core + Kotlin 薄壳），supersedes ADR-002 的纯Rust字面目标。
- 依据：iced不支持Android(官方仅Win/Mac/Linux/Web)；egui支持但immediate-mode观感朴素、重做318精致页成本极高。
- JS内核资产：不动（违铁律8+阻断社区源更新）。cutover：双跑+kill switch。

## 完成
- ADR-007/008/009落盘；ADR-002标注superseded；MAP过时Open questions清理。
- rust/core JNI crate：7个函数(normalize/similarity/variant/qualityRank/probe/lyricPos/pickBest)，桌面cargo test OK。
- cargo-ndk 4.1.2交叉编译 libluolin_core.so arm64(~2.7MB)，llvm-nm验证7个JNI符号导出，架构aarch64。
- Android POC(android-poc/)：LuolinCore.kt(JNI声明)+MainActivity(原生View展示6单元)+Gradle配置(AGP8.6.1/Kotlin2.0.21/compileSdk35)+.so。
- 清理3个安装日志；保留5个dump脚本(ground truth可复现来源)。
- 门禁4门全绿。

## 踩坑
- JNI函数返回JString需显式lifetime<'a>；闭包捕获mutable JNIEnv需let mut s。桌面编译不编cfg(android)段，这些错误只有cargo ndk交叉编译才暴露——必须真交叉编译验证。
- 环境：SDK34-37/NDK26+28/Java21齐备；无系统gradle，gradlew编译APK待环境就绪(见POC README)。

## APK编译实证（续）
- Gradle官方源超时→复用缓存Gradle9.5.0+腾讯镜像(Flutter工程同款)；AGP9内置Kotlin，移除kotlin-android插件；AGP升9.3.1。
- POC APK BUILD SUCCESSFUL(3.9MB)，zip实证含lib/arm64-v8a/libluolin_core.so+LuolinCore类。链路每环实证完成。

## 剩余
- 真机装机串测(设备adb离线待在线)。
- UI层318文件Kotlin重写(Wave3)。
- 本轮改动未commit。