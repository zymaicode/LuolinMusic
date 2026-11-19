# 卡顿+音源管理失效诊断与修复（2026-11-17）

## 用户反馈
1. 软件很卡 2. 音源管理没生效，很多洛林歌播不了，健康度/候选池/音源池没起作用。

## 诊断结论（有证据）
### 卡顿 — 本轮引入的回归，已修
- gfxinfo: Janky 87.8%、P50 48ms、P95 700ms；GPU仅1-3ms → CPU/主线程问题。
- 根因: 本轮StyleLin的LinDiscArtwork用了AnimationController.repeat()——项目明令禁止的120Hz空转反模式(spectrum_artwork.dart:30特意避免)。
- 修复: 改挂PlayerFrameDriver共享60fps节拍+后台停表。analyze 0 error。

### 音源管理 — 代码在生效，但感知失效有4个根因
1. **健康度确实在工作**: candidatesFor按successRate排序、isOpen熔断、recordOk/Fail记账，代码证实(luolin_source_service.dart:206/272/303-329)。但阈值3次失败即熔断10min偏激进。
2. **巡检100%失败**: 探活样本结构错配——search('kg')返回mg系结构(songmid/albumAudioId)，无kg取链必需的hash/types，必然无URL。动态样本修复尝试后仍未解决。
3. **候选池'不切换'是R-2红线设计**: 失败只提示'另有N个候选'不自动切源，用户误以为没用。需手动切换UI才让用户感知。
4. **可用源太少**: 3内置源(helloworld/xinghai/xinglan)，helloworld被前几轮测试禁用；剩2个巡检全失败。根子上可播源不足。

## 已做修复
- LinDiscArtwork repeat→PlayerFrameDriver（卡顿P0）。
- probeSource 固定hash→动态search+样本source分派（巡检，部分改善但未根治）。
- 门禁4门全绿。

## 教训
- 再用AnimationController.repeat()前先看spectrum_artwork的注释——项目为省电做了完整共享帧驱动体系，任何旋转/动画都应挂PlayerFrameDriver。这是本轮回归的根源:写新组件时没查项目约定。
- 多行数组拼接edit时oldTxt范围要精确——本次紧凑化probeSource时多包了后续方法尾巴，留出重复残留导致27个语法错，删残尾才修复。
- 探活样本跨平台结构不同(kg用hash/types一set、mg用copyrightId、tx用songmid)，固定样本不可用；但动态search返回结构也可能与取链需求错配，探活本质是弱验证，不该过度依赖。

## 下一步建议（需YG定）
1. 真机前台稳定态复测帧率(需解决input tap坐标漂移，用uiautomator dump精确定位)。
2. 重新启用helloworld并验证可用；评估熔断阈值3→5、冷却10min→3min。
3. 候选池加手动切换入口(R-2允许手动)，让'音源管理'对用户可见可用。
4. 探活降级为'仅标状态不入健康度'，或改用真实用户取链结果驱动全部健康度。