# A/B/C 卡顿优化测试版 — 体验说明

## 三个版本（可同时安装，不同 applicationId）
- **基线**：com.md3music.md3music（当前版本，已知卡）— 已装在设备
- **A**：com.md3music.janka（延迟初始化 WebView，首屏8秒无 Chromium）
- **B**：com.md3music.jankb（功能降级版：完全禁用洛林层，测流畅度天花板）
- **C**：com.md3music.jankc（清理 WebView 常驻定时器，降空闲 JS 活动）

## APK 位置
- A: `jank-abc/a/build/app/outputs/flutter-apk/app-lite-debug.apk`
- B: `jank-abc/b/build/app/outputs/flutter-apk/app-lite-debug.apk`
- C: `jank-abc/c/build/app/outputs/flutter-apk/app-lite-debug.apk`

## 安装（MIUI 需先开启 USB 安装）
设置 → 更多设置 → 开发者选项 → 打开「通过 USB 安装应用」
然后：`adb install -r <APK路径>`（三个都装）

## 测试建议
每个版本用几分钟，重点感受：首屏滑动、切歌、播放页歌词/封面交互、搜索响应、整体体感。
按 SCORECARD.md 打分（1-10）。

## 各方案代价（打分时参考）
- A：首次点洛林功能会等 WebView 初始化（约1-2秒）；之后正常
- B：洛林搜索/取链完全不可用（只测流畅度天花板，不测功能）
- C：音源脚本的 token 刷新等定时器被清，部分源可能失效；UI/酷狗功能不变

## 桌面名称（2026-11-27 重新打包，已装机）
- 洛林-A 延迟 / 洛林-B 禁洛林 / 洛林-C 清定时（三个图标已并排显示在桌面，一眼可辨）。
