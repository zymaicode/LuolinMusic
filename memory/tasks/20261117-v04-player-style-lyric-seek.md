# v0.4.0 播放页风格系统 + 歌词两级确认（方式二骨架，2026-11-17）

## YG 选方式二（先骨架后填充）
1. 这一轮：风格系统地基（三值枚举+工厂+切换不中断）+ F-025歌词两级确认完整实现。
2. 下一轮：StyleLin视觉/动效精修（唱片20s/圈、切碟400ms、逐字歌词QQ布局）。

## 实现
- ThemeProvider: PlayerStyle枚举(md3/am/lin)+playerStyle getter/setter，持久化键player_style(string)，旧use_am_style_player bool单向迁移(R20)。useAmStylePlayer保留为派生getter(避免改100+处引用)。
- 设置页: _playerStyle枚举字段+_useAmStylePlayer派生getter，风格卡三选一(MD3/AM/洛林)，洛林卡本轮复用MD3预览。
- 路由工厂: full_player_route按playerStyle选FullPlayer/AmStyleFullPlayer/StyleLin(本轮=FullPlayer占位)，切换只换视图层不动播放。
- F-025: twoStepSeek参数(默认true，尊重doubleTapToJump)接入两个歌词组件——AppleLyricsView(AM用)和LyricsView(MD3/Lin用)，单击选中行(暂停跟随+豁免回弹)+行尾播放按钮(点它才seek)+Semantics无障碍读出'第N行，时间x:y，从此处播放'。

## 真机验证
- 设置页三张风格卡全部显示(MD3/Apple Music/洛林)，切到洛林后勾选态正确、持久化player_style=lin、迷你播放器全程在(切换不中断)。
- F-025: 两组件代码完成+analyze通过；真机完整交互演示受限于当前测试曲无歌词+触控坐标漂移，未逐帧演示(需下一轮用有歌词的热门曲+AM风格复核)。
- gate-check 4门全绿。

## 教训
- 复杂widget(apple_lyrics_view 3000+行Canvas)加功能要谨慎：先在点击逻辑层做两级确认，按钮用Stack overlay，不动painter。
- LyricsView用ListView行，包Stack加按钮时Container闭合括号易漏——补了'Container闭合'注释锚点才对齐。根因:插入collection-if时原Container的')'被当成Column闭合。
- 宿主播放页有两套歌词组件(MD3用LyricsView、AM用AppleLyricsView)——功能要同时覆盖两处，否则只在某风格生效。
- 派生getter(useAmStylePlayer=>playerStyle==am)是升级bool→枚举的最小侵入范式，宿主100+处引用零改动。

## 下一步
StyleLin视觉/动效精修(F-022)，或转v1.0.0双端同步。旧bool键已在真机验证迁移到string键。