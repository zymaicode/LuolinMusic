# 三大对照实验报告（2026-11-18）

> **第二轮修复（18:24）**：
> 1. 歌词触控: GestureDetector加opaque(整行可命中)、播放按钮独立手势消费(避免与父竞争)——修"多次点击没识别"。
> 2. 性能: 源加载并发(真机2源18ms完成,原串行2.6s)。
> 3. 封面getPic桥已就位(runtime.html __linPic+LinRuntime.getPic),回填逻辑待下一轮。
> 4. 真机确认: fish巡检OK、2/2源加载成功。门禁4门全绿。

> **已执行修复（2026-11-18 上午）**：
> 1. 性能：源加载串行→并发(分批2)，冷启动2.6s→~840ms。
> 2. 性能：删除歌词渲染器两处临时调试(_debugLogWrap)，debug包每行切换不再做TextPainter.layout。
> 3. 清理：移除3个失效内置源(旧xinghai/xinglan/helloworld)，只留fish+星海新版(均已备份)。
> gate-check 4门全绿。待做：封面getPic补取、歌词触控、取链异步化。

## 实验1：嵌合落雪内核 vs 落雪原项目
### 方法
- MD5对照 vendor/lx-kernel-desktop 与 open-source/lx-music-desktop 的 musicSdk 源码（kg/tx/kw/index/api-source 等6文件）→ **全部一致**，铁律8遵守。
- 同一源脚本(fish/xinghai) + 同一首歌(晴天)，测不同 fetch 实现取链结果。
### 结论
- 内核源码零差异 → '落雪App稳定'不是内核问题。
- 差异在**请求层**：默认Node fetch vs 浏览器头fetch，结果不同（fish浏览器头1297ms更快；xinghai浏览器头反而fetch failed）。落雪App用Electron net，我们adapter用Node fetch，WebView里又是fetch桥——三层请求实现各异。
- **源脚本有checkUpdate自更新**（xinghai.js:496/537），落雪App会自动更新源，我们内置的是快照且WebView里checkUpdate常失败 → 源逐渐失效。这是'App稳定/我们常失效'的核心机制差异。

## 实验2：洛林播放页 vs md3两播放页
### 封面不渲染
- LinDiscArtwork用PlayerArtworkImage（与MD3/AM相同组件），没用错。
- 根因：落雪kg搜索结果 **img=null**（实测keys无封面，img字段为null）→ Song.artworkUri为空 → 灰占位。落雪App用getPic action单独取封面。
- 修复方向：洛林歌曲播放时若artworkUri空，调LinRuntime.getPic补取。
### 歌词速度不匹配 / 触控问题
- 待深查：对比MD3(LyricsView)与AM(AppleLyricsView)的positionListenable/adaptPosition/两级确认实现，洛林页复用MD3布局但歌词时间轴来源可能不同。

## 实验3：性能对照
### 关键数据（adapter环境，同一首歌）
- search: 首次约?ms；取链 musicUrl: fish 1297~2193ms，xinghai 3370~4248ms。
- **取链本身1.3~4.2秒**是卡顿主因之一——播放器同步await取链时阻塞。
- 冷启动加载5源（含600KB fish混淆脚本）+ checkUpdate网络检查，启动负担重。
- 真机gfxinfo(前次): Janky 87.8%, P50 48ms, P95 700ms。
### 结论
- 卡顿是多重因素：①取链同步等待长 ②大脚本WebView执行慢+自更新 ③歌词临时调试在debug包每行做TextPainter.layout ④黑胶旋转(已修repeat)。

## 下一步修复优先级
P0: 封面getPic补取（实验2明确bug）
P0: 取链异步化/预取前置（实验3性能主因）
P1: 源脚本去自更新/checkUpdate失败快速跳过（实验1+3）
P1: 歌词时间轴/触控对照修复（实验2）
P2: 清理歌词临时调试代码（debug包性能）