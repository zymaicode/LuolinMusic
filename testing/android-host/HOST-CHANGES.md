# Android 宿主改动清单（md3Music）

> 宿主副本在 `testing/android-host/md3Music/`，**不入版本库**（体积大、可从 open-source/ 重建）。
> 本文件记录我们对该副本做的**全部改动**，用于重建时复现。

## 重建步骤

```powershell
# 1) 复制宿主（排除 .git）
robocopy "<repo>\open-source\md3Music" "<repo>\testing\android-host\md3Music" /E /XD .git /MT:8

# 2) 清除只读属性（open-source 的文件是 ReadOnly）
attrib -R "<repo>\testing\android-host\md3Music\*.*" /S /D

# 3) 创建无空格 SDK junction
cmd /c mklink /J "E:\AndroidSDK" "E:\Program Files\Android\SDK"

# 4) 应用下列改动
# 5) flutter pub get && flutter build apk --debug --flavor lite
```

## 改动清单（按文件）

### 1. `android/local.properties`（新建）
```properties
sdk.dir=E:\\AndroidSDK
```

### 2. `android/settings.gradle.kts`
- `com.android.application` 版本：**9.0.1 → 9.3.1**（Flutter 3.50 要求）
- `dependencyResolutionManagement.repositoriesMode`：
  `PREFER_PROJECT`（原 `PREFER_PROJECT` 保留；关键是不要与 Flutter SDK 的 FAIL_ON_PROJECT_REPOS 冲突）

### 3. `android/build.gradle.kts`
- 保留 `allprojects { repositories { google(); mavenCentral(); jitpack } }`

### 4. `android/gradle/wrapper/gradle-wrapper.properties`
- `distributionUrl` → `https\://mirrors.cloud.tencent.com/gradle/gradle-9.5.0-all.zip`
  （原 9.1.0；AGP 9.3.1 要求 Gradle ≥ 9.5.0）

### 5. `android/app/build.gradle.kts`
- `ndkVersion` = `"28.2.13676358"`（保持原值；需用 sdkmanager 安装该 NDK）

### 6. `pubspec.yaml`
- 在 `assets:` 段新增：
```yaml
    # [Luolin] 洛林音源运行时（WebView 承载 lx.* 注入面）
    - assets/lin/
    - assets/lin/sources/
```

### 7. `lib/app.dart`
- 新增 import：
```dart
import 'modules/lin_selfcheck/lin_selfcheck_page.dart'; // [Luolin] 运行时自检
```
- `routes` 中新增：
```dart
'/lin_selfcheck': (_) => const LinSelfCheckPage(),
```
- `initialRoute` 改为（调试期直接进自检页）：
```dart
initialRoute: const bool.fromEnvironment('LUOLIN_SELFCHECK', defaultValue: true)
    ? '/lin_selfcheck'
    : (widget.showUserAgreement
        ? '/user_agreement'
        : (widget.showOnboarding ? '/onboarding' : '/')),
```
> ⚠️ 该改动**仅用于验证期**。正式接入时应移除，改为正常入口。

### 8. `lib/services/kugou_api/kugou_api_client.dart`
- **R35 后已无洛林相关改动**（原 fallback 钩子已移除）。
- 仅在 `getSongUrlWithFallback` 返回 null 前保留一句注释，说明"此处故意不接洛林源"。

### 8.1 `lib/modules/settings/settings_page.dart`
- **已撤销**此前加入的"洛林音源"二级入口（违反 F-026"独立页面非设置二级页"）。

### 8.2 `lib/app.dart`
- 新增路由：`'/lin_sources': (_) => const LuolinSourcePoolPage()`
- 新增 import：`modules/lin_source/luolin_source_pool_page.dart`
- `initialRoute` 支持 `--dart-define=LUOLIN_ROUTE=/xxx` 调试跳转（默认走正常入口）

### 8.3 `lib/modules/user/user_center_page.dart`
- 登录态：`_buildActionGrid` 之后插入 `LuolinSourcePoolCard`
- 未登录态：登录按钮下方插入 `LuolinSourcePoolCard`（音源不依赖账号）
- 新增 import：`widgets/luolin_source_pool_card.dart`

### 8.4 `lib/modules/search/search_page.dart`
- 搜索框 `trailing` 增加"洛林音源"图标按钮 → `pushNamed('/lin_sources')`

### 8.5 `pubspec.yaml` assets（R35 后新增）
```yaml
assets:
  - assets/lin/
  - assets/lin/sources/          # 内置/示例音源脚本
  - assets/lin/musicsdk-shim/    # Node API 打桩（漏注册会导致 aes.js 不进 APK）
```

**内置源脚本（`assets/lin/sources/`，2026-11-17 更新）**：
- 保留：`xinglan.js`（星澜聚合，13QQ/11酷狗/9网易后端）、`xinghai.js`（星海）、`helloworld.js`（HelloWorld）—— 均经沙箱实测可取真实酷狗 CDN 音频流（206/audio/mpeg/MP3魔数）。
- 移除：`huibq.js`（上游 lxmusicapi.onrender.com 已 503）。
- 三个源来自 `pdone/lx-music-source`，合约校验通过（@name 头 + lx.on('request') + musicUrl）；同步在 `testing/lin-android/assets/lin/sources/`。

### 8.5b `android/app/src/main/res/xml/network_security_config.xml`（明文 CDN 白名单）
base-config `cleartextTrafficPermitted=false`（默认禁明文），domain-config 白名单新增：
- `kugou.com`（含子域）—— 酷狗媒体 CDN。
- `stream.tencentmusic.com` —— MV 饭拍 CDN。
- `qqmusic.qq.com`（含子域，2026-11-17 加）—— **洛林源取链 QQ 音乐 CDN** `ws.stream.qqmusic.qq.com` 仅 http；不加则取链成功但 ExoPlayer CleartextNotPermitted 播不出声。已真机验证：加后 posUs 1s→8s 持续推进。
- `127.0.0.1` / `localhost` —— 本地 Rust API 服务。
> 注意：只放具体 CDN 子域，不放开整个 qq.com（账号接口走本地 Rust HTTPS）。

### 8.6 `lib/modules/settings/settings_page.dart`
- **已撤销**音源池二级入口（违反 F-026「独立一等公民」）。

### 8.7 `pubspec.yaml` 依赖
- 新增 `file_picker: ^13.3.3`（导入本地 .js）
- 已有 `path_provider` / `shared_preferences` 用于源文件存储与顺序/启停持久化

## 新增文件（非改动）

| 路径 | 来源 |
|---|---|
| `assets/lin/lin-runtime.js` | `testing/lin-android/assets/lin/lin-runtime.js` |
| `assets/lin/runtime.html` | `testing/lin-android/assets/lin/runtime.html` |
| `lib/services/lin/lin_runtime.dart` | `testing/lin-android/lib/lin_runtime.dart` |
| `lib/modules/lin_selfcheck/lin_selfcheck_page.dart` | 本项目新写（仅自检用，7+1 步验证） |
| `lib/services/lin/luolin_source_service.dart` | 本项目新写（R35 同级并列取链服务） |
| `lib/modules/lin_source/luolin_source_pool_page.dart` | 本项目新写（音源池独立页，F-026） |
| `lib/widgets/luolin_source_pool_card.dart` | 本项目新写（我的页入口卡片） |
| `assets/lin/sources/huibq.js` | `testing/lx-adapter/.cache/sources/builtin_huibq.js` |

同步命令：
```powershell
Copy-Item -Force testing/lin-android/assets/lin/*  testing/android-host/md3Music/assets/lin/
Copy-Item -Force testing/lin-android/lib/lin_runtime.dart  testing/android-host/md3Music/lib/services/lin/
Copy-Item -Force testing/lin-android/lib/luolin_source_service.dart  testing/android-host/md3Music/lib/services/lin/
Copy-Item -Force testing/lin-android/lib/luolin_source_pool_page.dart  testing/android-host/md3Music/lib/modules/lin_source/
Copy-Item -Force testing/lin-android/lib/luolin_source_pool_card.dart  testing/android-host/md3Music/lib/widgets/
Copy-Item -Force testing/lin-android/lib/lin_selfcheck_page.dart  testing/android-host/md3Music/lib/modules/lin_selfcheck/
```

## Flutter SDK 侧改动（工具链，非项目）

| 文件 | 改动 | 原因 |
|---|---|---|
| `packages/flutter_tools/gradle/settings.gradle.kts` | `FAIL_ON_PROJECT_REPOS` → `PREFER_PROJECT` | 插件模块各自声明仓库会冲突 |

> ⚠️ 改 SDK 文件不可版本化，升级 Flutter 会丢失，需重做。

---

## Android 运行时资产（testing/lin-android/assets/lin/）

| 文件 | 作用 | 体积 |
|---|---|---|
| `lin-runtime.js` | 纯 JS 版 lx.*（含 inflate + 老 WebView 垫片） | 18 KB |
| `runtime.html` | WebView 承载页（callId 双通道 + Dart fetch 桥） | 15 KB |
| `lin-md5.js` | 纯 JS 同步 MD5 | 3.3 KB |
| `lin-sha.js` | 纯 JS SHA-1/SHA-256 | 5.4 KB |
| `lin-buffer.js` | 最小 Buffer（base64/hex/concat） | 4.2 KB |
| `musicsdk.bundle.js` | **落雪 musicSdk 单文件 IIFE（源码零改动）** | 304 KB |
| `musicsdk-shim/{crypto,zlib,dns,lyric-utils-kg}.js` | Node API 打桩 | 共 11 KB |
| `sources/*.js` | 音源脚本 | — |

**musicsdk.bundle.js 由 `toolchain/bundler` 生成**，不要手改：
```powershell
cd toolchain/bundler && node bundle-musicsdk.js
```

## 调试：USB 数据线供网

手机无 WiFi 时可用数据线借电脑网络（详见 memory/errors/20261116-android-webview-network.md）：
```powershell
node toolchain/scripts/usb-net-proxy.mjs           # 1. 起代理
adb reverse tcp:18080 tcp:18080                    # 2. 反向映射
flutter build apk --dart-define=LUOLIN_PROXY=http://127.0.0.1:18080   # 3. 注入
```
