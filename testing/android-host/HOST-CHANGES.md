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
- 新增 import：`import '../lin/luolin_fallback_service.dart';`
- `getSongUrlWithFallback` 末尾（返回 null 之前）插入落雪补足钩子：
```dart
// [Luolin] 落雪补足：仅在酷狗全档失败时介入（决策 R1；铁律 10 可逆）
if (LuolinFallbackService.instance.enabled) {
  final luolin = await LuolinFallbackService.instance.tryResolve(
    musicInfo: <String, dynamic>{'hash': hash, 'source': 'kg'},
    preferredSource: 'kg',
    quality: _luolinQuality(quality),
  );
  if (luolin != null) return luolin;
}
```
- 新增静态方法 `_luolinQuality(String)`（酷狗档位 → 落雪 quality 枚举）

> 这是**唯一**的业务代码侵入点。删除上述 import + 钩子 + 方法，宿主即完全还原。

## 新增文件（非改动）

| 路径 | 来源 |
|---|---|
| `assets/lin/lin-runtime.js` | `testing/lin-android/assets/lin/lin-runtime.js` |
| `assets/lin/runtime.html` | `testing/lin-android/assets/lin/runtime.html` |
| `lib/services/lin/lin_runtime.dart` | `testing/lin-android/lib/lin_runtime.dart` |
| `lib/modules/lin_selfcheck/lin_selfcheck_page.dart` | 本项目新写（仅自检用，7+1 步验证） |
| `lib/services/lin/luolin_fallback_service.dart` | 本项目新写（A4 补足层，默认关闭） |
| `assets/lin/sources/huibq.js` | `testing/lx-adapter/.cache/sources/builtin_huibq.js` |

同步命令：
```powershell
Copy-Item -Force testing/lin-android/assets/lin/*  testing/android-host/md3Music/assets/lin/
Copy-Item -Force testing/lin-android/lib/lin_runtime.dart  testing/android-host/md3Music/lib/services/lin/
Copy-Item -Force testing/lin-android/lib/luolin_fallback_service.dart  testing/android-host/md3Music/lib/services/lin/
Copy-Item -Force testing/lin-android/lib/lin_selfcheck_page.dart  testing/android-host/md3Music/lib/modules/lin_selfcheck/
```

## Flutter SDK 侧改动（工具链，非项目）

| 文件 | 改动 | 原因 |
|---|---|---|
| `packages/flutter_tools/gradle/settings.gradle.kts` | `FAIL_ON_PROJECT_REPOS` → `PREFER_PROJECT` | 插件模块各自声明仓库会冲突 |

> ⚠️ 改 SDK 文件不可版本化，升级 Flutter 会丢失，需重做。