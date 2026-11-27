# A/B/C 卡顿优化体验打分表

三个 APK 可同时安装（不同 applicationId）：
- 基线：com.md3music.md3music（当前版本，已知卡）
- A：com.md3music.janka（延迟初始化）
- B：com.md3music.jankb（轻量JS引擎）
- C：com.md3music.jankc（降WebView竞争）

## 打分维度（每项 1-10 分，10 最好）
| 维度 | 基线 | A | B | C |
|---|---|---|---|---|
| 首屏滑动流畅度 | | | | |
| 切歌响应 | | | | |
| 播放页交互(歌词/封面) | | | | |
| 搜索响应 | | | | |
| 洛林歌首次可播等待 | | | | |
| 整体体感 | | | | |

## 备注
- 洛林功能可用性（能否搜到/播到洛林歌）单独记录，不计入流畅度分。
- 请在实际使用几分钟后打分。

## 自动验证结果（2026-11-27，已装机）
- A：前6秒0条洛林日志（WebView未启动），8秒后加载3条 → 延迟生效 ✅
- B：12秒0条LinRuntime/WebView日志 → 洛林完全禁用 ✅
- C：12秒3条LinBoot/quiesce日志、无崩溃 → 定时器清理生效 ✅
- 三个 APK 均已 adb install 成功，可同时安装共存。

## 启动方式
adb shell monkey -p com.md3music.janka -c android.intent.category.LAUNCHER 1
adb shell monkey -p com.md3music.jankb -c android.intent.category.LAUNCHER 1
adb shell monkey -p com.md3music.jankc -c android.intent.category.LAUNCHER 1
