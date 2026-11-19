# v0.4.0 StyleLin 视觉精修完成（2026-11-17）

## 方案演进（重要决策）
最初想做独立 StyleLinFullPlayer 页面，侦察后发现：
- FullPlayer 是 4000 行巨物，歌词加载深嵌(_fetchLyrics+LyricParserChain+credit filter)，独立页复刻成本极高易不一致。
- 项目已有成熟圆盘能力(SpectrumArtwork/频谱圆盘/kSpectrumDiscCoverActive)，但强绑频谱柱、8s/圈，不符PRD(纯黑胶20s/圈)。
- **最终方案**：FullPlayer 加 styleLin 参数 → 封面构建处优先返回自建 LinDiscArtwork 黑胶 → 其余100%复用FullPlayer(进度/歌词/控制/切歌/手势全都有)。低风险、真视觉、可逆。

## 实现
- LinDiscArtwork: 黑胶唱片，20s/圈匀速旋转(AnimationController.repeat，暂停stop冻结角度=变速保角)、中心标签、唱针(400ms落臂,播放turns=0.06/暂停-0.12)、角度纯函数linDiscAngle(elapsedMs)。
- FullPlayer: 加styleLin字段(const兼容,默认false)、_isDiscCover=频谱开关||styleLin、_buildCoverArtwork里styleLin优先return LinDiscArtwork。
- 路由工厂: PlayerStyle.lin → FullPlayer(styleLin:true)。
- 门禁脚本gate-check.ps1测试列表加lin_disc_artwork_test.dart。

## 验证
- 3个角度单测全过(20s=2π/10s=π/匀速线性)。
- 真机: 洛林播放页显示大黑胶唱片+中心音符标签+右上唱针(暂停态抬起)，完整播放控件复用；player_style=lin持久化(上轮证)；切换不中断(上轮证)。
- gate-check 4门全绿。

## 教训
- 面对4000行宿主巨物，'加参数开分支复用主体'远优于'复制造新页'——第三套风格只需差异化封面就能成立，强行独立页是过度工程。
- PRD的'20s/圈'不要硬套现成的8s频谱圆盘——建独立角度纯函数(可单测)更准。
- 唱针位置初版在圆盘右上外侧(暂停抬起态)。播放落臂角度0.06较小，若想搭在唱片上可调turns或alignment；当前暂停态视觉可接受。

## 状态
v0.4.0完整收口(风格系统+F-025歌词两级确认+StyleLin黑胶视觉)。下一里程碑: v1.0.0双端同步(Windows暂缓) 或 开源发布准备(AGPL-3.0)。