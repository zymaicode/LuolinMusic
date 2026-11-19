# 卡顿 + 音源管理失效诊断（2026-11-17）

> **2026-11-19 补充测量**：
> - 冷启动TotalTime 5792ms；Dart bootstrap仅735ms(diagnostics 179→preferences 660→bootstrap_ready 735)，首帧first_frame 3135ms、原生Activity开销约2.6s。Dart层优化空间小，瓶颈在Flutter引擎/原生启动。
> - 黑胶AnimatedBuilder原每帧重建BoxShadow+ClipOval+PlayerArtworkImage整棵子树，已改为child透传(每帧只更新Transform角度)——确定性性能改进。
> - 探活认知纠正：探活机制正常，它准确报告xinghai2令牌失败=上游真挂了；user_api脚本无search能力，用LinRuntime.search拿样本是唯一可行方式。之前"探活失效是bug"的判断不准确。
> - gfxinfo对该debug flavor统计恒为0帧(暂停态无渲染+统计路径问题)，帧率实测未果；需用户指具体卡顿场景针对性优化。

> **补充：晴天播放失败完整根因链（22:48 实测）**
> 用户播洛林'晴天'(Hi-Res)失败，逐层定位到三层根因：
> ① **冷启动时序**：队列恢复取链(47.771s)早于源加载(48.157s)0.4s→误判'未配置洛林取链源'。已修(bootstrap ready Completer+取链前await)。
> ② **音质映射**：Hi-Res→flac24bit，但内置kg源不支持→候选全被踢。已修(改映射hires+候选质量兜底)。
> ③ **社区源失效(非代码)**：修复①②后真实错误暴露——xinghai'获取服务器令牌失败'、xinglan'Timeout 4s'，网络正常(ping 0%丢包)，确认是上游源本身失效。这才是'很多歌播不了'的最终根因。
> 结论：代码层三个bug已修(时序/音质/卡顿)，但可播放性最终受限于社区源生态。下一步需启用helloworld或导入新源。

> **已执行修复（2026-11-17 晚）**：
> 1. 卡顿P0已修：LinDiscArtwork 去掉 AnimationController.repeat()，改挂 PlayerFrameDriver 共享60fps节拍（后台熄屏自动停表）。这是本轮StyleLin引入的回归。
> 2. 巡检已尝试修：probeSource 从固定失效hash改为动态search取样本+样本source分派，但真机验证样本结构仍为mg系(songmid/albumAudioId)非kg系(hash/types)，探活仍失败——根因是 bundle search('kg') 返回结构与取链所需不匹配，非简单可修，见下方根因。
> 3. 门禁4门全绿；卡顿修复后未做可靠前台稳定态帧率复测（真机交互坐标漂移，采样时机不可靠）。

## 一、卡顿诊断

### 硬证据
- 真机 gfxinfo: Janky frames 87.8%、P50=48ms、P95=700ms（正常应<10ms）；GPU时间仅1-3ms → 卡顿在CPU/主线程，不在GPU。
- 全项目 .repeat() 仅6处，其中 **lin_disc_artwork.dart:42/50（本轮StyleLin黑胶组件）用了 AnimationController.repeat()**——这是项目明令禁止的反模式。

### 根因1（确定，本轮引入的回归）
LinDiscArtwork 用 `_ctrl.repeat()` 驱动唱片旋转：Ticker 每帧 scheduleFrame，120Hz屏整页被拉到120fps空转。
项目已有解决方案 [PlayerFrameDriver]（core/services/player_frame_driver.dart）：把60fps驱动挂到同一节拍+后台熄屏停表。
spectrum_artwork.dart:30、wavy_playback_line.dart:129 都特意避免了 repeat，我新增时违反了项目约定。
→ 修复：LinDiscArtwork 改用 PlayerFrameDriver 订阅（复用 SpectrumDiscSpin 共享相位更佳）。

### 根因2（待真机复核）
gfxinfo 是累积统计且抓时app在后台（焦点NotificationShade），P95含历史卡顿；需在前台播放态重测确认repeat修复后的改善幅度。

## 二、音源管理失效诊断

### 硬证据（冷启动日志）
- 只加载 2/3 源：xinghai + xinglan；helloworld.js 文件在 assets 但被持久化 disabled（前几轮测试留下）。
- 巡检探活 100%失败：xinghai '无URL(样本问题)'、xinglan '异常' → 巡检模块实质失效。
- LinGov 载入存活等级2条（状态机在运行）。

### 根因1：探活样本失效
probeSource 用固定 hash B3A52A7A958BF0AED0EBFBA2E9A818B7（晴天kg）探活，该 hash 对聚合源已取不到URL/异常。
上轮工程加固把它改成'失败不计健康度'避免了污染，但副作用是巡检永远探不出可用信息——健康度只剩真实取链驱动，巡检形同虚设。

### 根因2：健康度确实在生效，但太脆弱
代码证实健康度参与resolve：candidatesFor按successRate排序(206)、isOpen熔断过滤(272)、recordOk/recordFail记账(303/314/320/329)。
但 consecutiveFails≥3 即熔断(阈值3)，聚合源偶发失败3次就进熔断10min，用户感知'源失效'。

### 根因3：候选池'不切换'是设计，非bug（R-2红线）
CandidatePool 在搜索时填充、失败时只在灰化标签提示'另有N个候选源'，按 R-2 绝不自动切换。
用户期待'音源管理让歌都能播'，但产品红线禁止静默切源——这是认知差，需靠更好的手动切换UI而非改红线。

### 根因4：真正可播源不足
3源里1个被禁、2个巡检失败；helloworld 若启用需真机验证是否可用。可用源少是'很多歌播不了'的根本。

## 三、修复优先级
P0 卡顿：LinDiscArtwork 改 PlayerFrameDriver（本轮回归，必须修）。
P1 巡检：探活样本改为'先search取真实hash再探'，或探活失败也记一个独立probe状态供面板展示（不进熔断记账）。
P2 源：真机验证 helloworld 是否可用，可用则重新启用；评估熔断阈值3是否过激进。
P3 体验：候选池手动切换入口（R-2允许手动，只禁静默），让'候选池'对用户可见可用。