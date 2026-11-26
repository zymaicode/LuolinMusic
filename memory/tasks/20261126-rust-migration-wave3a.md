# Rust迁移Wave3a — Kotlin原生导航壳（2026-11-26）

## 完成
- ADR-010 Wave3分批方案：3a导航壳→3b列表类→3c治理类→3d播放页(53文件最复杂)→3e其余。
- Kotlin原生6主tab导航壳MainActivity（发现/收藏/LaunchPad/本地音乐/洛林音源/我的），替代Flutter导航。
- DiscoverView：真实UI页面经JNI调Rust core(normalize+similarity)做歌曲智能匹配可视化。
- LinSourceView：经JNI调qualityRank+probe显示音源治理状态。
- APK BUILD SUCCESSFUL（缓存Gradle9.5+腾讯镜像，AGP9内置Kotlin）。门禁4门全绿。

## 关键验证
UI层→JNI→Rust链路在真实页面代码中验证通过（不只是POC单页）。Kotlin只做View渲染，全部逻辑在Rust core。

## 真机验证（2026-11-26，通过）
- 设备授权后用 adb install 装机成功（MIUI USB 安装开关开启后）。
- MainActivity 前台、logcat 无 JNI 崩溃。
- 发现 tab：Rust JNI 算出的归一化+相似度真机显示正确（晴天→1.0、晴天Live→0.3333333333333333、Remix→0.2857142857142857、QingTian→0.0），与 Dart ground truth 一致。
- 洛林音源 tab：qualityRank 2/3/4 + probe BadStatus，Rust JNI 正确。
- 关键：INSTALL_FAILED_USER_RESTRICTED 需 MIUI「通过 USB 安装应用」开关；adb kill-server 触发 USB 调试授权。

## 剩余
- Wave3b/c/d/e 继续（ADR-010）。
- Wave3b/c/d/e 按ADR-010逐批迁移。
- 本轮改动未commit。