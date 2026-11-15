# 20261115 Android 构建环境踩坑与解法（md3 宿主）

> 环境：Windows 11 24H2 / Flutter 3.50.0 / Dart 3.14.0 / JDK 21 / Android SDK 37 / NDK 28.2.13676358
> 目标：把 open-source/md3Music 复制到 testing/android-host 并成功构建 APK
> 结论：**BUILD SUCCESSFUL，产出 app-lite-debug.apk（129.58 MB）**

## 坑 1：Android SDK 路径含空格，Flutter 拒绝
- 现象：`flutter doctor` 报 "Android SDK location currently contains spaces, which is not supported... causes problems with NDK tools"
- 原因：SDK 装在 `E:\Program Files\Android\SDK`
- 解法：建目录 junction 到无空格路径，并把 `ANDROID_HOME`/`ANDROID_SDK_ROOT` 指向它
  ```
  cmd /c mklink /J "E:\AndroidSDK" "E:\Program Files\Android\SDK"
  ```
- 项目侧：`android/local.properties` 写 `sdk.dir=E:\\AndroidSDK`

## 坑 2：仓库模式冲突（最关键）
- 现象：`Error resolving plugin [id: 'dev.flutter.flutter-plugin-loader'] > Build was configured to prefer settings repositories over project repositories but repository 'maven' was added by settings file`
- 根因：**Flutter SDK 自带** `packages/flutter_tools/gradle/settings.gradle.kts` 里写死
  `RepositoriesMode.FAIL_ON_PROJECT_REPOS`；而 md3 的插件模块（fluttertoast / m3e_core / record_android 等）
  在各自 build.gradle 中声明了仓库 → 冲突。
- 解法（两处都要改）：
  1. Flutter SDK：`E:\dev\flutter\packages\flutter_tools\gradle\settings.gradle.kts` 改为 `PREFER_PROJECT`
  2. 项目：`android/settings.gradle.kts` 的 `dependencyResolutionManagement` 改为 `PREFER_PROJECT`
     并保留 `android/build.gradle.kts` 的 `allprojects.repositories`（含 jitpack）
- 注意：改 SDK 文件属于"改工具链"，**换机器/升级 Flutter 会丢**，需记录在案。

## 坑 3：Gradle 版本过低
- 现象：`Your project's Gradle version (9.1.0) is lower than Flutter's minimum supported version of 9.3.1`
- 更深一层：AGP 9.3.1 又要求 **Gradle ≥ 9.5.0**
- 解法：`android/gradle/wrapper/gradle-wrapper.properties` 的 distributionUrl 改为
  `https\://mirrors.cloud.tencent.com/gradle/gradle-9.5.0-all.zip`
- 坑中坑：该文件里有一行**被注释掉的** distributionUrl，用字符串 replace 容易改到注释行 →
  必须只改以 `distributionUrl=` 开头的行。

## 坑 4：AGP 版本过低
- 现象：Flutter 要求 AGP ≥ 9.3.1（`gradle_utils.dart: templateAndroidGradlePluginVersion = '9.3.1'`）
- 解法：`android/settings.gradle.kts` 中 `com.android.application` 由 9.0.1 → **9.3.1**

## 坑 5：NDK 缺失 + 自动下载卡死
- 现象：`Failed to install the following SDK components: ndk;28.2.13676358`；
  随后 Gradle 自动下载长时间挂起（NDK 目录只有 1 个残缺文件，无 source.properties）
- 处置：
  1. 删掉残缺目录 `E:\AndroidSDK\ndk\28.2.13676358`
  2. 用 sdkmanager 手动装（**注意 JAVA_HOME 必须指向真实 JDK 目录**）：
  ```
  $env:JAVA_HOME='C:\Program Files\Java\latest\jdk-21'
  & 'E:\AndroidSDK\cmdline-tools\latest\bin\sdkmanager.bat' --sdk_root='E:\AndroidSDK' --install 'ndk;28.2.13676358'
  ```
  3. 装完约 **2173 MB**
- 坑中坑：`JAVA_HOME` 指向 `C:\Program Files\Java\latest`（是目录但非 JDK 根）会报
  "JAVA_HOME is set to an invalid directory"；真实 JDK 在 `...\latest\jdk-21`。
- 坑中坑 2：**不要**为了绕过 NDK 去改 app 的 `ndkVersion`——插件模块会用 `flutter.ndkVersion`，
  改一处不解决问题；且装好 28.2 后忘记改回会再次报错（本次实际踩到）。

## 坑 6：Flutter 引擎产物下载被重置
- 现象：`Could not GET 'https://storage.googleapis.com/download.flutter.io/...' > Connection reset`
- 根因：`packages/flutter_tools/gradle/resolve_dependencies.gradle.kts:17` 读取环境变量
  `FLUTTER_STORAGE_BASE_URL`，未设置时用 `storage.googleapis.com`
- 解法：构建前设置
  ```
  $env:FLUTTER_STORAGE_BASE_URL='https://storage.flutter-io.cn'
  $env:PUB_HOSTED_URL='https://pub.flutter-io.cn'
  ```
- 注意：Gradle daemon 会缓存环境，改完先 `Stop-Process java` 再构建。

## 坑 7：全局 gradle init.gradle 干扰
- 本机 `C:\Users\ZYM\.gradle\init.gradle` 注入了阿里云镜像 + `allprojects.repositories`，
  会加剧坑 2 的仓库模式冲突。
- 解法（临时）：构建期间把 init.gradle 改名，构建后恢复。

## 坑 8：公开导出树缺端侧分离模型
- 现象：`端侧分离模型缺失：android/app/src/stemsep/assets/stem/mss-model.tflite`
- 原因：md3 公开导出未包含该 4,902,660 B 模型；默认 flavor 需要它
- 解法：改用 `--flavor lite`
  ```
  flutter build apk --debug --flavor lite
  ```

## 坑 9：MIUI 拒绝 USB 安装
- 现象：`INSTALL_FAILED_USER_RESTRICTED: Install canceled by user`（Redmi M2104K10AC / Android 13）
- 原因：MIUI "USB 安装"开关未开；adb install 与 pm install 均被拦
- 处置：需用户在手机端手动开启 设置 → 更多设置 → 开发者选项 → **USB 安装**
  （APK 已 push 到 `/data/local/tmp/luolin.apk`，也可用文件管理器手动安装）

## 可复现构建脚本（推荐固化为 toolchain/scripts/build-android.ps1）
```powershell
# 前置：E:\AndroidSDK junction 已建；NDK 28.2 已装；Flutter 在 E:\dev\flutter
$init='C:\Users\ZYM\.gradle\init.gradle'; $bak="$init.luolin-disabled"
if (Test-Path $init) { Move-Item -Force $init $bak }
try {
  Get-Process java -EA SilentlyContinue | Stop-Process -Force -EA SilentlyContinue
  $env:FLUTTER_STORAGE_BASE_URL='https://storage.flutter-io.cn'
  $env:PUB_HOSTED_URL='https://pub.flutter-io.cn'
  $env:ANDROID_HOME='E:\AndroidSDK'
  $env:ANDROID_SDK_ROOT='E:\AndroidSDK'
  cd '<repo>\testing\android-host\md3Music'
  & 'E:\dev\flutter\bin\flutter.bat' build apk --debug --flavor lite
} finally {
  if (Test-Path $bak) { Move-Item -Force $bak $init }
}
```

## 防再犯
1. 构建 Android 前先跑 `toolchain/scripts/env-check.ps1` 与 flutter doctor。
2. **不要**为了绕问题改 `ndkVersion`/`compileSdk` 之类，先判断缺失组件能否装。
3. 改 Flutter SDK 内文件必须在 memory 记录（工具链改动不可版本化）。
4. Gradle 报错先看"是谁强制了仓库模式"——很可能是 Flutter SDK 而非项目本身。
