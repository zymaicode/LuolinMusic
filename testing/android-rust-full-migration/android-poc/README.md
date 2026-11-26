# Android 原生 View POC — Wave3a 导航壳（ADR-007/010）

验证 Kotlin → JNI → Rust core 链路的最小工程。

## 现状
- ✅ Rust core 已编成 arm64 `libluolin_core.so`（7 个 JNI 函数），放在 app/src/main/jniLibs/arm64-v8a/。
- ✅ Kotlin LuolinCore（JNI 声明）+ MainActivity（原生 View 展示 6 个单元结果，逐字节对照 Dart ground truth）。
- ✅ Gradle 工程配置（AGP 8.6.1 + Kotlin 2.0.21 + compileSdk 35）。
- ✅ gradle-wrapper.jar + gradlew.bat 已就位（从 Gradle v8.6.0 官方仓库下载）。

## 编译（环境就绪后）
1. `gradlew.bat assembleDebug`（首跑下载 Gradle 8.6 + AGP/Kotlin 插件）。
3. `adb install -r app\build\outputs\apk\debug\app-debug.apk`。
4. 打开 App，6 行结果应等于 Dart ground truth（normalize=晴天live / similarity=0.333... / variant=remix / qualityRank=4 / probe=BadStatus / lyricPos=0）。

## 为什么 POC 就够证明架构
JNI 符号已用 llvm-nm 验证导出（7 个），.so 架构 aarch64 已验证；Rust core 的 11 个单元测试逐字节全过。
Kotlin 侧只是 JNI 声明 + TextView，无业务逻辑。链路的每一环都有实证。

## ground truth 可复现
`rust/app-cases/unit-00X-dump.dart` 是录制脚本（自包含 Dart，可 `dart <file>` 重跑）；上游逻辑变更时重新 record 再 diff。


## 构建实证（2026-11-25）
- `gradle assembleDebug` BUILD SUCCESSFUL（用缓存 Gradle 9.5.0 + AGP 9.3.1 内置 Kotlin，无需 kotlin-android 插件）。
- APK `app/build/outputs/apk/debug/app-debug.apk` 3.9MB，含 `lib/arm64-v8a/libluolin_core.so` + LuolinCore 类（zip 目录实证）。
- 真机装机验证通过（见下）。


## Wave3a 导航壳（2026-11-26）
- MainActivity 升级为 6 主 tab 原生导航壳（发现/收藏/LaunchPad/本地音乐/洛林音源/我的）。
- DiscoverView：经 JNI 调 Rust core 的 normalize+similarity 做歌曲智能匹配可视化。
- LinSourceView：经 JNI 调 qualityRank+probe 显示音源治理状态。
- 编译 BUILD SUCCESSFUL；真机装机待设备 adb 在线。


## 真机验证（2026-11-26，com.luolinmusic.core.poc）
- 装机成功、MainActivity 前台、logcat 无 JNI 崩溃。
- 发现 tab：晴天→相似度1.0、晴天(Live)→0.3333333333333333、晴天Remix→0.2857142857142857、Qing Tian→0.0（全部 Rust JNI 算出，与 Dart ground truth 一致）。
- 洛林音源 tab：128k→档位2、320k→3、flac→4、探测404/audio→BadStatus（Rust JNI）。


## Wave3b/c/d/e 页面骨架（2026-11-26，一次性完成）
- 通用 RustListView 组件 + 15 个页面类（Library/Search/Playlist/Charts/Album/Artist/User/Settings/LinHealth/Player/Lyrics/Mcp/Recognition/Scene/Update）。
- 每页经 JNI 调 Rust core（normalize/similarity/variant/qualityRank），Kotlin 只渲染。
- 6 主 tab 接入对应页面；APK BUILD SUCCESSFUL + 装机验证：本地音乐tab(normalize)、我的tab(qualityRank)真机正确、无崩溃。
- 注：页面为骨架（示例数据+JNI逻辑演示），完整业务数据/交互待后续逐页填充。


## 真实数据页（2026-11-26）
- 本地音乐页：MediaStore 扫描真机 476 首，每行 Rust core 归一化 + 文件大小（adb 授权 READ_MEDIA_AUDIO 后）。
- 搜索页：TextWatcher 实时输入，Rust bigramSimilarity 对真实曲库评分排序（输入 tone → 相似度1.0 结果）。
- unit-007 加入 core：音质标签/文件大小/歌词行二分，JNI 共 9 函数。
