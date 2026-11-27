# A/B/C卡顿优化体验测试版交付（2026-11-27）

## 背景
YG要求对根因(耦合层常驻WebView)测A/B/C三个方案，体验打分由YG完成。

## 三个测试子区 testing/jank-abc/
- A(com.md3music.janka)：延迟初始化——bootstrap从冷启动改为延迟8秒加载，首屏无Chromium。验证：前6秒0条洛林日志、8秒后3条 ✅
- B(com.md3music.jankb)：功能降级版——完全禁用洛林层(enabled=false)，测流畅度天花板。验证：12秒0条WebView日志 ✅
- C(com.md3music.jankc)：清理WebView常驻定时器——runtime.html加__linQuiesce()+bootstrap加载后调用。验证：3条quiesce日志、无崩溃 ✅

## 交付
- 三个APK均131.3MB、含native .so、adb install成功、可共存。
- SCORECARD.md打分表(6维度)、README.md安装/启动说明、各子区DESIGN.md。
- commit f9c97d1已push；gitignore排除build/.dart_tool/target/jniLibs。门禁4门全绿。

## 待YG
体验三个版本并在SCORECARD.md打分，据此决定采用哪个方案(或组合)。

## 踩坑
- applicationId可改但namespace必须与源码package一致(否则Kotlin编译失败)。
- 三子区并行构建抢sqlite3 native asset下载锁→串行+从成功子区拷hooks_runner缓存解决。
- C的bootstrap调LinRuntime.quiesce需加import。