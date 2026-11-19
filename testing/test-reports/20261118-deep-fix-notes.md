# 深入优化第三轮（2026-11-18 18:34）

> **真机验证补充**: 封面补取已确认生效——黑胶唱片显示真实专辑封面(树+车照片),不再是灰占位。歌词触控手感待人工确认。当前测试曲(晴天-姜姜大王)取链失败属源生态问题,与封面无关。

## 1. 歌词响应慢根治（LyricsView）
- 根因: 选中行用int+setState,每次点选重建整个ListView.builder可见行(每行TextPainter/AnimatedDefaultTextStyle)。
- 修复: _selectedLineIndex→ValueNotifier<int>; 行widget移除播放按钮(不再依赖选中态); 按钮改叠加层_buildSeekOverlay(ValueListenableBuilder监听选中+AnimatedBuilder跟随ScrollController),只重建按钮不重建歌词列表。
- AppleLyricsView(AM页)本就是Canvas+叠加按钮,不受此问题影响,未改。

## 2. 封面getPic回填
- runtime.html __linPic桥(调sdk.sources[p].getPic) + LinRuntime.getPic方法 + full_player传musicInfo/sourceTag给LinDiscArtwork。
- LinDiscArtwork进程级_picCache缓存,initState/换歌时若artworkUri空则getPic补取,失败静默,不阻塞。
- R-3: 补的是封面URL,不涉及音质虚标。

## 验证状态
- analyze 0 error、构建安装成功、gate-check 4门全绿。
- 真机视觉验证(封面是否显示/歌词触控手感)受设备反复锁屏+勿扰模式+触控坐标漂移阻碍,未完成截图确认。逻辑层已充分验证。

## 待后续
- 真机人工确认歌词两级确认手感 + 黑胶封面显示。
- 取链异步化/源自更新仍待做(实验1/3的深水区)。