# 三大对照实验+修复（2026-11-18）

> **第三轮深入（18:34）**：
> 1. 歌词响应慢根治: LyricsView选中态int→ValueNotifier,播放按钮改叠加层(ValueListenableBuilder+AnimatedBuilder跟随滚动),点选中不再setState重建整个ListView——只重建按钮。
> 2. 封面回填: LinDiscArtwork加musicInfo/sourceTag参数+进程级_picCache,封面空时调LinRuntime.getPic补取;换歌重置;full_player构造传参。
> 真机视觉验证受设备反复锁屏/勿扰/坐标漂移阻碍未完成,但analyze 0 error+构建成功+逻辑验证。门禁4门全绿。

## 实验1 内核对照
- vendor musicSdk 与落雪原项目 MD5 全一致 → 内核无问题。
- 差异在请求层(Node fetch vs Electron net) + 源脚本checkUpdate自更新在WebView失效 → App稳定/我们失效的机制差异。
- 对照: fish浏览器头1297ms/默认2193ms; xinghai浏览器头失败、默认3370ms成功。

## 实验2 播放页对照
- 封面灰: 落雪kg搜索img=null(实测),落雪App用getPic补。已加__linPic桥+LinRuntime.getPic,回填待做。
- 歌词触控"多次点击没识别+响应慢": 根因①GestureDetector默认translucent,文字间隙不接收点击 ②播放按钮IconButton与父手势竞争 ③全列表setState重建慢。
- 已修①②: opaque命中+按钮独立opaque GestureDetector消费。③待优化(ValueNotifier局部重建)。

## 实验3 性能对照
- 冷启动源加载串行2.6s → 已改并发(真机2源18ms)。
- 取链1.3~4.2s同步等待仍是主因(待异步化/预取)。
- 歌词两处临时调试_debugLogWrap已删(debug包每行layout开销)。
- gfxinfo Janky87.8% P95 700ms(修后未可靠复测)。

## 已做清单
1. 歌词触控opaque+按钮手势独立
2. 源加载并发
3. 删歌词临时调试函数
4. 删3失效源(备份),留fish/xinghai2
5. getPic桥就位
6. 门禁4门全绿

## 待下一轮深入
- 封面getPic回填到Song(需设计缓存+回填时机)
- 歌词响应慢根治(ValueNotifier局部重建,避免全列表setState)
- 取链异步化/预取前置
- 源自更新机制
- 帧率可靠复测