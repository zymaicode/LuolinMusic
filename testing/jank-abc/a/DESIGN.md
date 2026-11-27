方案 A — 延迟初始化 WebView
改动：bootstrap 冷启动不再 loadScript；首次真正使用洛林功能（搜索洛林/播放洛林歌）时才 ensureReady + 加载源。
预期：首屏无 Chromium 常驻→流畅；代价：首次点洛林功能会等 WebView 初始化（约1-2s）。
对比基线：当前 flutter-ui-preserved（冷启动即加载，已验证卡）。