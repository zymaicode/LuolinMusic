# T-064 正式标识 applicationId=com.luolinmusic（2026-12-03）

## 先审计，别盲改
全仓 `com.md3music` 命中 **656 个文件 / 1371 次** —— 但绝大多数是 `testing/jank-abc` 实验区，
和 Kotlin 的 `package`/`import` 行。真动手前必须分清三类：
1. **applicationId**（用户/系统可见）→ 必须改；
2. **namespace**（编译期包名）→ 与标识无关，改了要搬目录树；
3. **MethodChannel 名 / 自用广播 ACTION** → 纯双端字符串键，与 appId 无关。

## 关键发现：留了扩展口
`build.gradle.kts` 早已写成：
```kotlin
applicationId = providers.gradleProperty("md3ApplicationId").getOrElse("com.md3music.md3music")
```
这是给 CI「原子随身听兼容包」用的覆盖入口。所以 T-064 只需改 **默认值**，不动任何结构。

## 只改一处的理由
Dart+Kotlin 共 170+ 处 MethodChannel/ACTION 字符串。改了要双端同步改，收益为零、风险极高。
`authorities` 用 `${applicationId}` 占位，自动跟随，无需手改。

## 真机验证（不是只看编译过）
- `pm list packages` 出现 `com.luolinmusic`；dumpsys 显示 versionCode=54 / versionName=6.3.0；
- 启动**无崩溃、无通道错误**（若通道名与 appId 有关联，这里必炸）；
- authority 实测：`com.luolinmusic.fileprovider`、`com.luolinmusic.flutter.share_provider`、
  `com.luolinmusic.flutter.image_provider` —— 全部自动跟随；
- 洛林源加载 2/2、探活 OK，播放链路正常。

## 副作用（已告知用户）
换 applicationId = 装了个**新应用**，旧 `com.md3music.md3music` 数据不迁移。
按 R20（禁止设备内降级），不做数据搬迁。