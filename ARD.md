# ARD.md — 进度与任务文档

> 职责：按 PRD、TRD 对项目目标细化，规划任务，记录项目进度。
> 更新规则：任务状态变化、里程碑达成、需求/方案变更时立即更新本文件。

## 1. Project Goal Decomposition
- 总目标：以落雪音源为内核、酷狗概念版为表现层，自研音源治理层，做一款双端（Android + Windows）音乐软件。
- 细化路径：PRD 定功能 → TRD 定方案 → testing 验证 → main-code 落地 → ARD 回写 → memory 沉淀。

## 2. Milestones
| 里程碑 | 内容 | 状态 |
|---|---|---|
| M0 | 项目分区、五项文档、开源参考仓库就位 | ✅ 已完成 |
| M1 | 定位与产品模型定稿（双源**同级并存** / 混合歌单 / 保活） | ✅ 已完成 |
| M2 | 技术方案定稿（P1 音源实测 + 适配层验证 + 架构确认）→ **v0.0.1** | ✅ 已完成（2026-11-16） |
| M2a | **Android 内核跑通（A1~A5）**：构建环境 / WebView 承载 lx.* / 取链 / crypto 桥 / 源治理层 | ✅ 已完成（2026-11-16） |
| M2b | **洛林搜索源落地**：musicSdk 打包进 WebView（A-2）+ 双源并列展示（A-3） | ✅ 已完成（2026-11-16） |
| M3 | **v0.1.0 Android**：双源并列搜索 + 逐条取链 + 全源面板（验证核心假设）；**v0.2.0 Android**：混合歌单 + 存活等级；**v0.6.0 Windows**：EchoMusic 打通 | ✅ v0.1.0 功能+验收+三项优化(并发抢答/巡检/预取TTL)全完成；红线M1b/M3/M4/M5达标；M2a经并发抢答复测P95=919ms已达标；覆盖率受生态制约未达95%(非代码缺陷)；混合歌单仓储+候选池已建；下一 v0.2.0 |
| M4 | **v0.3.0** 智能导入 + AI 操作引擎；**v0.4.0** 第三套播放页 + 歌词交互 | 待开始 |
| M5 | **v1.0.0 前置**：双端同步 + 接力播放 | 待开始 |
| M6 | **v1.0.0 开源发布**（AGPL-3.0、社区文档、发版检查清单、双轨分发就绪） | 待开始 |

## 3. Task Board
| ID | 任务 | 关联 | 状态 | 备注 |
|---|---|---|---|---|
| T-001 | 建立六大项目分区（英文路径） | CLAUDE.md | ✅ 已完成 | main-code / testing / toolchain / open-source / backup / memory |
| T-002 | 编写五项文档体系 | CLAUDE.md | ✅ 已完成 | CLAUDE/AGENT/PRD/TRD/ARD |
| T-003 | 克隆 4 个开源仓库到 open-source | TRD §1 | ✅ 已完成 | md3Music / EchoMusic / lx-music-mobile / lx-music-desktop；origin 为官方地址 |
| T-004 | 项目通读（onboarding）与实况核对 | — | ✅ 已完成 | 见 memory/tasks/20261115-T-004 |
| T-005 | 定位与产品模型定稿（R1~R9 讨论收敛） | PRD §4 | ✅ 已完成 | 双源并存、成员级真值分流、Work/Recording、零改动适配 |
| T-006 | 五项文档 v2 回写（定位定稿版） | PRD/TRD/ARD | ✅ 已完成 | 2026-11-15 |
| T-007 | P1 源可用性矩阵实测 | TRD §3.4 | ✅ 已完成 | 内置 4 源冷启 4/4；社区源仅 huibq 在线（现已 503）；详见 test-reports/20261115-community-source-availability.md |
| T-008 | lx-adapter 适配层验证 | TRD §3.2 | ✅ 已完成 | Node 侧 4/5 平台搜索通过（kg/kw/tx/mg）；真机同样 4/4 |
| T-009 | Windows 端打通（child_process + 插件 final-fallback） | TRD §3.3 | 待开始 | 依赖 T-008 |
| T-010 | Android 端打通（**实际采用 WebView 承载**，非 QuickJS） | TRD §37.3 | ✅ 已完成 | 方案变更见 R-WebView 备注；A1~A5 全部完成 |
| T-011 | 治理层数据模型与候选池 | TRD §6/§7 | ✅ 已完成(核心) | CandidatePool：L1身份recordingId+variant隔离+TRD7.1评分+阈值；内存可重建 |
| T-012 | 保活状态机（A/B/C/D 迁移与冷却） | PRD F-004 / TRD §7.1b | ✅ 已完成 | LinAliveStateMachine：取链结果+候选池驱动A/B/C/D迁移、C级10min冷却、L3绑定直达A、事件流；5单测通过；真机面板显示B关注3首。只标注不删数据不换源(R-2/R-5) |
| T-013 | 混合歌单本地层（Android，接预留模型） | PRD F-002 | ✅ 已完成(仓储层) | LocalPlaylistRepository：单一容器+成员级真值分流+完整快照+schema单向升级；UI接入待后续 |
| T-014 | 混合歌单本地层（Windows，从零新建） | PRD F-002 | 待开始 | EchoMusic 无本地歌单 |
| T-015 | outbox 云操作队列（local-first + 刹车） | TRD §7.4 | ✅ 已完成（核心） | 2026-12-03：CloudOutbox(折叠/同向幂等/账号隔离/退避1s-5s-30s-5m-30m上限6/403永久/AUTH暂停)；CloudOutboxRunner(启动+30s周期消费当前账号)；收藏与取消收藏失败入队且本地照常生效；我的收藏页顶部待处理提示+重试。12单测。未做：verify-before-retry |
| T-016 | ~~自动替换开关~~ → **双源并列展示开关** | PRD F-008 | 待开始 | R35 后语义变更：不再有"替换"，改为并列展示开/关 |
| T-017 | 双端同步（仅落雪部分 + 墓碑 + L3） | PRD F-010 | 待开始 | 载体待选 |
| T-018 | 根仓库 git init 与 v0.0.1 基线 | CLAUDE.md | ✅ 已完成 | GitHub LuolinMusic（私有）已推送；当前 HEAD 13ab8bc |
| T-019 | 环境检查（env-check.ps1） | TRD §11 | ✅ 已完成 | Flutter 3.50 已装于 <FLUTTER_HOME> |
| T-020 | open-source 洁净度校验脚本 | AGENT.md | ✅ 已完成 | 4 仓全洁净 |

| T-021 | 切源体验 4 项硬指标定标准（转圈/爆音/位置/歌词） | PRD F-012 | 待开始 | 验收基准 |
| T-022 | 并发抢答 vs 串行选型（请求成本模型） | TRD §7.3 | ✅ 已完成 | 已选并发(T-090)，真机P95 5417→919ms |
| T-023 | 独占输出/直通模式的格式回退策略 | TRD §11 | 待开始 | 结构性矛盾 |
| T-024 | F-015 全源可用性面板 | PRD F-015 | ✅ 已完成（见 §3 末 T-024 行） | 只读视图；2026-11-17 落地 /lin_source_health |
| T-025 | F-016 一键全源体检 | PRD F-016 | ✅ 已完成（核心） | 2026-12-03：LinPlaylistHealthScanner(只扫洛林成员/单轮100首/250ms间隔/可取消)+歌单页AppBar入口+进度与结果面板(原因标签)。未做:一键重新绑定/批量查找/忽略(R-4需用户显式确认) |
| T-026 | F-017 取链诊断解释 | PRD F-017 | ✅ 已完成 | 2026-12-03：诊断面板已有源/耗时/失败尝试；本轮修R35表述违规(「是否切源」→「本次命中+并列说明」,不再把并列写成切换)+尝试过程补音质。入口:列表长按菜单。未做:播放页来源标签入口 |
| T-027 | F-018 时间轴偏移自学习 | PRD F-018 | ✅ 已完成（核心） | 2026-12-03：LyricOffsetCalibration换源位置连续性测Δ(三重闸门:≥2样本±120ms/|Δ|≥100ms/|Δ|≤2000ms)+接入_trySwitchCandidate与位置流+mergeFromCalibration(用户手动值优先);7单测。未做:音频起始静音解码分析、真机量化验收 |
| T-028 | F-019 智能预取 | PRD F-019 | ✅ 已完成(洛林部分) | 洛林预取+25min TTL(T-092)；酷狗CDN预取本就有 |
| T-029 | F-020 双端接力播放 | PRD F-020 | ⏸ 阻塞 | 依赖 Windows 端（EchoMusic，未开始）；单端无法闭环验证 |

| T-030 | F-021 跨平台歌单解析与导入（复用 LX songList） | PRD F-021 | ✅ 已完成 | WebView桥+重建bundle；真机解析35首 |
| T-031 | F-021 跨平台匹配与导入向导（预览/落点/报告） | PRD F-021 | ✅ 已完成 | 导入页第三Tab；源四模式；真机端到端 |
| T-032 | F-022 播放页风格规格 v1 | PRD F-022 / TRD §31 | ✅ 已完成 | TRD §31定稿：三值枚举PlayerStyle(md3/am/lin)+工厂+切换不中断；StyleLin本轮复用MD3占位 |
| T-033 | F-022 第三套风格+枚举注册表（共用player_provider） | PRD F-022 / TRD §31 | ✅ 已完成 | ThemeProvider三值枚举+设置三卡+路由工厂；StyleLin=复用FullPlayer全部能力+LinDiscArtwork黑胶唱片(20s/圈单测3项+唱针400ms落臂+中心标签)；切换不中断；真机黑胶视觉验证通过 |
| T-034 | F-023 MCP/HTTP 统一操作引擎（读+干跑优先） | PRD F-023 | 待开始 | 参考 md3 modules/mcp |
| T-035 | F-024 指令 DSL + 规则文档 + dry-run 执行入口 | PRD F-024 | 待开始 | 与 T-034 共用引擎 |

| T-036 | F-025 歌词行选中播放（两级确认+跟随状态机） | PRD F-025 / TRD §32 | ✅ 已完成 | AppleLyricsView+LyricsView双组件接入twoStepSeek：单击选中(暂停跟随/豁免回弹)+行尾播放按钮+无障碍语义；默认启用、尊重doubleTapToJump设置；analyze通过 |
| T-096 | F-027 音源治理可视化面板 | PRD F-027 | ✅ 已完成 | LinGovernancePage三模块可视化：音源池(源卡+平台chips+启停开关+成功率)、健康度(源×平台二维成功率/连败/熔断/待验证)、候选池(Recording分组+副本/评分/来源+清理)；三模块补只读快照接口(不污染_health)；真机三模块全验证；gate-check 4门全绿 |
| T-037 | 账号模型与数据归属 | TRD §18 | ✅ 已完成 | 2026-12-03（核心）：ownerAccount+账号过滤+_fullList防丢+清云缓存+adopt。2026-12-03（剩余）：MemberAccountPolicy(未登录→需登录账号/归属不符→需登录账号X/无归属→放行不误伤)+MemberAccountStore(收藏时记归属,上限500,只存元数据)+列表项灰化标签。未做:双端同步account_id(F-010未启动) |
| T-038 | 灰化原因标签与多次点击引导 | PRD F-009 | ✅ 已完成 | 2026-12-03：UnplayableReason 6类归一(失败码+旧文本兜底);列表项显示灰化原因标签;点击分级(1静默/2轻提示/3面板);面板含去洛林找同曲+不再提示(负向记忆持久化);长按沿用原菜单。11单测 |
| T-039 | 数据生命周期（TTL/compaction/50MB 上限） | TRD §19 | ✅ 已完成 | 2026-12-03：统一sweep+启动与每日定时+审计留痕;blocklist.purgeExpired/outbox.compact。2026-12-03（强化）：超50MB触发**分级压缩**(级1温和/级2激进),绝不碰用户资产(导入源/待处理队列/歌单),级别2后仍超只记日志;可注入预算便于单测。**修复真bug**：旧体积统计对StringList键调getString抛TypeError被吞→ownBytes恒0→告警从未生效。4单测 |
| T-040 | 备份包导出/导入 + 结构版本迁移 | TRD §19.2 | 待开始 | 与同步分开 |
| T-041 | 歌单组织（文件夹/标签/排序/置顶） | PRD | 待开始 | 产品新功能 |
| T-042 | 性能预算实测与低端机降级 | TRD §20 | 待开始 | 数值待定 |
| T-043 | 开源发布准备（LICENSE/NOTICE/社区文档/脱敏检查） | TRD §21 | 待开始 | M6 |

| T-044 | F-026 音源管理页（源列表/启停/排序/健康度） | PRD F-026 | ✅ 已完成 | **已提升为主导航第 6 个主页面**（2026-11-16 用户定调）；727 行，真机验证通过 |
| T-045 | 导入源沙箱与兼容层 | TRD §22.3 | ✅ 已完成 | 2026-12-03：LinSourceValidator(上游规则+hash+4MB上限)、LinSourceVerifier(loadScript+init 真验证，不靠正则猜混淆)、_bridgeHttp 网络护栏(仅HTTPS+禁内网/回环/云元数据)、_allowScriptCall 频率护栏(120/min+20s冷却)、LinSourceAudit(导入/拒绝/删除/启停环形200条脱敏)；16单测通过。内存硬上限未实现(已标注) |
| T-046 | ~~搜索扇出~~ → **双源并列搜索预算与错峰** | TRD §23 | 🔄 进行中 | Android 版已跑通（891ms/4平台）；预算 6s 按冷启动实测校准 |
| T-047 | 时钟校正与直链提前续期 | TRD §24 | ✅ 已完成 | 2026-12-03：ClockSkewService从Date头校正(>24h拒采),getCachedUrl用校正时间,urlRenewAhead=60s提前续期防断流;6单测 |
| T-048 | 队列恢复重验 | TRD §25 | ✅ 已完成 | 2026-12-03：RestoredQueueVerifier(本地>洛林在线>酷狗,按sourceTag原属平台不跨源)+_verifyRestoredQueue后台跑(30条/12s预算,不阻塞UI,失败只灰化);5单测 |

| T-049 | ~~搜索渐进扩大（L0~L3）~~ → **双源并列（方案 A）** | TRD §23 | ✅ 已完成（Android） | R35 废止渐进扩大；改为两源并列混排 |
| T-050 | 取链源与搜索源分层（自定义源仅参与取链） | TRD §22.5 | ✅ 已完成 | 2026-12-03 核查确认：搜索只走 musicSdk bundle(不遍历_caps)；取链按 actions contains musicUrl 过滤。补 debugRegisterCaps 测试缝+6条分层锁死单测；TRD §22.5.1 记录 urlProvider 未落池的原因与替代方案(取链诊断) |
| T-051 | user_api 兼容层 surface | TRD §22.6 | ✅ 已完成（核查） | `assets/lin/lin-runtime.js:305-368` 已提供 request/send/on/EVENT_NAMES/utils.crypto{aesEncrypt,aesDecrypt,rsaEncrypt,randomBytes,md5}/utils.buffer{from,bufToString}/utils.zlib{inflate,inflateRaw}/version 2.0.0/env desktop；Dart 侧桥接 md5/aesEncrypt/aesDecrypt/rsaEncrypt 齐全(`lin_runtime.dart:151-158`，走宿主 Rust /lin/crypto)。已知未实现：zlib.deflate/deflateRaw（Android 抛 not implemented，脚本极少用） |
| T-052 | "我喜欢"系统歌单（混合成员 + 云端收藏分离） | PRD §4.11 | ✅ 已完成 | 见下方执行表 T-052（红心本地化 11-17 + 详情页合并显示 12-02） |

| T-053 | 命名消歧（酷狗 / 洛林·酷狗）全链路落地 | TRD §26 | 待开始 | UI+文档+日志 |
| T-054 | 二维健康度 (provider_id, platform) | TRD §27.2 | ✅ 已完成 | scriptId|platform 二维key，T-085 起就有 |
| T-055 | 导入源生命周期（本地存储/更新确认/启停/审计） | TRD §28 | ✅ 已完成 | 2026-12-03：LinSourceRegistry(sourceUrl/sha256/version/体积元数据)+LinSourceUpdateService(重下载→结构校验→运行时验证→差异弹窗→用户确认才落盘,禁静默)+启停持久化+审计串联；文件导入明确提示无法检查更新；7单测通过 |
| T-056 | 搜索交互细节 | TRD §29 | ✅ 已完成（核心） | 2026-12-03：防抖300ms/源内去重跨源不合并/着色预算15条6s(不写健康度)/全源重试入口(仅失败平台出现,每会话1次)。5单测。未做:显式全源搜索的账号态扩展 |

| T-057 | 音频层兼容（解码能力硬过滤 / HLS 标记 / 焦点策略） | TRD §31 | ✅ 已完成 | 2026-12-03（首轮）：LinFormatGuard设备解码降级+deviceUnsupported不计健康度。2026-12-03（剩余）：LinStreamKindDetector(Content-Type优先/URL后缀剥query/fail-open)+streamKind写入取链结果与诊断面板+HLS禁下载守卫；§31.3焦点策略核查确认结构上已满足(无重解析路径,已留证据)。未做:HLS投屏转封装(无投屏功能) |
| T-058 | SQLite 单写者 + 歌单 revision CAS + 导入串行 | TRD §32 | 待开始 | 架构决定 |
| T-059 | 开发者调试面板 | TRD §33 | ✅ 已完成（核心） | 2026-12-03：音源治理行长按进面板;治理现状(候选/黑名单/队列/存储/时钟/账号);重置类6项;LinDebugOverrides故障注入(net/gone/srv/rate/auth/right/empty,默认关闭且接入resolve);6单测。未做:诊断包导出/三档清数据/账号态切换 |
| T-060 | 双轨分发（版本号/versionCode/schema 降级保护） | TRD §30.1-30.2 | 待开始 | beta 领先 1~2 版 |
| T-061 | 测试版遥测（脱敏/预览/限流/签名/仅 beta） | TRD §30.3 | 待开始 | 正式版无上传口 |
| T-062 | 歌曲×源黑名单与候选负反馈 | TRD §31.1 | ✅ 已完成（核心） | 2026-12-03：LinSourceBlocklist按(songId,scriptId)记失败,连续3次→7天屏蔽,成功即清;resolve(songId:)过滤黑名单候选;设备不支持跳过且不计健康度。7单测。未做:用户音质上限软偏好 |

| T-063 | 单向升级落地（upgrade-only 迁移 + schema 高版本拒绝启动 + 发布纪律） | TRD §30.5 | 待开始 | 禁止设备内降级 |

| T-064 | 正式标识 applicationId=com.luolinmusic | CLAUDE.md §1 / R21 | ✅ 已完成 | 2026-12-03：build.gradle.kts 默认 applicationId 改为 com.luolinmusic（保留 md3ApplicationId 覆盖入口给 CI 原子随身听兼容包）。**刻意不改** namespace / Kotlin 包路径 / MethodChannel 名 / 自用广播 ACTION（Dart+Kotlin 共 170+ 处，与 appId 无关，改了零收益高风险）。真机验证：新包安装成功、启动无崩溃、无通道错误、FileProvider 等 authority 均自动变 com.luolinmusic.*、洛林源加载 2/2 探活 OK。⚠️ 换 id = 新应用，旧数据不迁移 |
| T-065 | 播放页注册表预留输入模式变体（touch/dpad） | TRD §34.2 | 待开始 | 远期 TV/车机留口 |

| T-066 | v0.1.0 量化验收指标（M1~M6）落 PRD | PRD §10.1 | ✅ 已完成 | 初值待 P1 校准 |
| T-067 | 反幻觉协议与红线写入 CLAUDE/AGENT | CLAUDE §6.2/6.3；AGENT §11-13 | ✅ 已完成 | 开工前置 |
| T-068 | P1 矩阵脚本骨架与 hash 验证方案 | testing/api-tests | 进行中 | 骨架已建，待 adapter |

| T-069 | GitHub 仓库建立（LuolinMusic，私有） | R22 | ✅ 已完成 | remote origin 已配，未推送 |

| T-070a | user_api 运行时（lx.* 注入面 + 沙箱 + 派发 + 校验） | TRD §22.4/22.6 | ✅ 已完成 | 夹具源跑通，302ms；真实源待验 |

| T-070b | 社区源取链打通（端到端验证） | TRD §22.6.1 | ✅ 已完成 | huibq 成功；5 源仅 1 可用（huibq 现已 503，由 T-087 换 3 新源） |

| T-070c | 取链内容级校验（时长比对）与同平台优先策略 | TRD §7.6 | ✅ 已完成 | kw→huibq 完整 270s |
| T-071 | 内置源清单与缓存（冷/热/离线三态） | TRD §22.7 | ✅ 已完成 | 4 源冷启 4/4，离线 4/4 |

| T-072 | 多源并行 + 健康度 + 熔断（url-resolver / health） | TRD §7.2/§27 | ✅ 已完成 | 首轮 1745ms 选优；二轮熔断跳过 |

| T-073 | 可播放性解码级验证（PCM 解码 + 内容检测） | TRD §7.6 | ✅ 已完成 | 269.75s / rms 0.22 / 98.5% 非静音 |
| T-074 | 扬声器出声验证（L4） | TRD §7.6 | ✅ 已完成 | MCI：269.8s / mode=playing / 推进 2530ms |

| T-075 | sidecar HTTP 契约（127.0.0.1 + token + 搜索/取链/健康度） | TRD §4/§13.2 | ✅ 已完成 | 401 生效；取链 2518ms |

| T-076 | Android 构建环境打通（Flutter 3.50 + Gradle 9.5 + AGP 9.3.1 + NDK 28.2） | TRD §37 | ✅ 已完成 | app-lite-debug.apk 182MB |
| T-077 | Android 运行时 A2：WebView 承载 lx.* | TRD §37.3 | ✅ 已完成 | ready + inited 通 |
| T-078 | Android 运行时 A3：取链链路（真机） | TRD §37.3 | ✅ 已完成 | 拿到真实 hash B3A52A7A… |
| T-079 | crypto 桥（纯 JS 同步 md5 + Rust aes/rsa） | R34④ | ✅ 已完成 | 17/17 与 Node 一致 |
| T-080 | A4：洛林源并列取链层 | TRD §37.4 | ✅ 已完成 | 已改写为 LuolinSourceService（同级并列 + 独立熔断），真机验证通过 |
| T-081 | 筛选当前可用社区源（huibq 已 503） | — | ✅ 已完成 | 由 **T-087** 解决：实测筛选出星澜/星海/HelloWorld 三源内置，并识别排除假源 qingliang。原记录（6 候选仅 haitangw 在线且 VIP 曲 201）保留作历史 |

| T-082 | A-2'：musicSdk 打包进 WebView 并可搜索 | TRD §37.5 | ✅ 已完成 | 304KB IIFE；真机 kg 151ms / kw 486ms / tx 733ms / mg 618ms 全部通过 |
| T-083 | A-3：双源并列展示（R35 方案 A） | PRD F-007 / TRD §23 | ✅ 已完成 | 真机 82 条并列 / 891ms / 100% 带 sourceTag；播放取链已由 T-085 接通 |
| T-084 | 洛林音源提升为主导航第 6 个主页面 | PRD F-026 | ✅ 已完成 | 2026-11-16 用户定调；6 Tab；「我的」重复入口已移除 |
| T-085a | 数据载体：Song 增加 linMusicInfo + 洛林 _toSong 填完整 raw map | TRD §37.2 | ✅ 已完成 | 完整 raw map 落地（types/逐音质hash/songmid 等），向后兼容 |
| T-085b | 入口按 sourceTag 分流 + quality 映射 + 跳过酷狗登录门 | TRD §37.2 / PRD F-014 | ✅ 已完成 | 三条主入口 + 7 处边缘路径全分流转洛林源；0 跨源借用 |
| T-085c | 洛林取链失败灰化+原因标签，不弹酷狗弹窗不跳下一首 | TRD §23.4 / PRD F-009 | ✅ 已完成 | 真机：点击洛林条目仅 1 次取链+灰化，next 连锁 0 次 |
| T-086 | 冷启动自动加载已启用的洛林取链源 + 无源失败文案 | TRD §22.7 / PRD F-014 | ✅ 已完成 | LuolinSourceBootstrap 挂 runBootstrap；真机 loaded 3/3，点播从'无启用的源'变为真实取链 |
| T-087 | 实测筛选并内置稳定洛林源（星澜/星海/HelloWorld） | TRD §22.7 / T-081 | ✅ 已完成 | 网络检索+沙箱真实取链实测；3源返回真酷狗CDN 206/audio/mpeg；移除失效huibq；真机冷启动加载3/3 |
| T-088 | 健康度修正：LinUrlProbe 内容级探测后才记 OK | TRD §7.5/§7.6 | ✅ 已完成 | Range 探测 200/206+audio/* 才记 OK；真机 xinghai 瞬时失败如实记 0% |
| T-024 | F-015 全源可用性面板（只读 + 音源页入口） | PRD F-015 | ✅ 已完成 | /lin_source_health 独立页，展示平台/健康度/实测；真机两源实测 OK |
| T-090 | A 并发抢答取链（治 M2a） | TRD §7.3 | ✅ 已完成 | resolve改并发(上限3/先探测通过者胜/callId丢弃在途)；真机复测P50=346ms/P95=919ms(16样本/0失败)，较串行5417ms提速5.9倍，M2a达标 |
| T-091 | B 社区源巡检闭环（治 M1 覆盖） | TRD §22.7 / T-081 | ✅ 已完成 | health加needsRevalidation(24h)、音源页标⚠️待验证、bootstrap冷启3s后并发2探活；失效只标注不删(R-5) |
| T-092 | C 洛林源首包预取+TTL（治 M2b） | PRD F-019 | ✅ 已完成 | 预取写回记_linPrefetchAt、25min TTL过期重取；即时取链也记时；静默失败 |
| T-093 | 混合歌单 UI 接入（用户无感） | PRD F-002 / T-013 | ✅ 已完成 | **已改到"我的收藏"页**：本地歌单混入"我创建的歌单"分组，点进去标准PlaylistPage、走localSongs不调云端(实测0次)、未登录也显示；真机TestMix 113首。音源页特殊入口已移除 |
| T-094 | 候选池接入播放失败再生 | PRD F-005/F-012 / T-011 | ✅ 已完成 | 搜索结果两两归池(同身份+同variant)；失败灰化标签显示'另有N个同曲候选源'；**只提示不自动切换(R-2)** |
| T-095 | 存活等级 SQLite 持久化（schema版本+单向升级） | TRD §6/T-012 | ✅ 已完成 | LinGovernanceDb(lin_governance.db,schema v1单向升级)；bootstrap冷启loadInto+事件驱动saveLevel；重启不丢 |
| T-052 | "我喜欢"系统歌单（混合成员+云端收藏分离） | PRD §4.11 | ✅ 已完成 | LocalPlaylistRepository加sys:favorite(洛林成员完整快照仅本地)；toggleFavorite洛林分支**绝不调addPlaylistTracks(R-1)**；真机红心实心+云写0次  **2026-12-02 补完**：`我喜欢`详情页(PlaylistPage id=sys:favorite)合并显示洛林成员——`_linFavSongs` 前置拼接+来源徽章如实标注+计数含洛林+云端失败时不再误报「加载失败」/不再同时显示空态；6单测(酷狗不入本地/去重/同曲异源各存/移出不删他人/完整快照持久化)。 |
| T-037 | 账号模型与数据归属 | TRD §18 | ✅ 已完成 | 2026-12-03（核心）：ownerAccount+账号过滤+_fullList防丢+清云缓存+adopt。2026-12-03（剩余）：MemberAccountPolicy(未登录→需登录账号/归属不符→需登录账号X/无归属→放行不误伤)+MemberAccountStore(收藏时记归属,上限500,只存元数据)+列表项灰化标签。未做:双端同步account_id(F-010未启动) |
| T-030 | 智能歌单导入-解析层（复用LX songList） | PRD F-021 / TRD §14 | ✅ 已完成 | entry.js加getPlaylist re-export(不改vendor源码)+重建bundle+__linSongList桥+LinRuntime+Dart解析服务；真机粘贴QQ链接解析晨跑活力站35首 |
| T-031 | 智能歌单导入-向导UI（预览/落点/报告） | PRD F-021 | ✅ 已完成 | 导入页第三Tab「洛林链接」：歌单名(三方原名可改)+源四模式+逐首勾选；酷狗探测35首中33有源默认勾选正确；新建本地混合歌单；真机端到端通过 |

状态取值：待开始 / 进行中 / 测试中 / 已完成 / 阻塞

## 4. Progress Log
- **2026-11-15（地基）**：完成项目分区与五项文档初版；4 个开源仓库克隆完成。
- **2026-11-15（通读与核对）**：Agent 通读全员文档与四仓源码，核出两处文档/实况偏差（见 §6）。
- **2026-11-15（定位定稿）**：经十轮讨论确定最终定位——**落雪音源内核 + 酷狗概念版表现层 + 自研音源治理层**；确认双源并存（酷狗主/落雪补）、账号不动、混合歌单（成员级真值分流）、Work/Recording 三层身份、落雪内核零改动适配。
- **2026-11-15（文档回写）**：五项文档升级为 v2 定位定稿版；决策全过程存 `memory/decisions/20261115-positioning-luolin-music.md`（R1~R9）。
- **2026-11-15（功能范围扩张）**：新增 F-015~F-020 六项增值功能（全源面板 / 一键体检 / 原因解释 / 偏移自学习 / 智能预取 / 双端接力）；新增统一原则"落雪不插手酷狗云"与"本地源优先"。
- **2026-11-15（三项新功能）**：评估并通过 F-021 智能歌单导入（复用落雪 songList 解析层，解析成本几乎为零）、F-022 播放页（原拟重构）、F-023 开放接口（MCP + 本地 HTTP，md3 已有 `lib/modules/mcp` 可对齐）、F-024 网页 AI 指令执行（DSL + dry-run）。
- **2026-11-15（播放页改为并存）**：F-022 由"重构"改为"**新增第三套风格 + 可切换**"（复用 md3 已有 `use_am_style_player` 机制，升级为枚举注册表）；新增 F-025 歌词行选中播放（已有 `onSeek` 基础，改为"两级确认"）。成本降一档，风险由"摘器官"降为"加器官"。
- **2026-11-15（文档同步）**：五项文档同步至 R14；CLAUDE 增决策索引，AGENT 增安全规则与 UI 规则，PRD 增跨端功能矩阵与 Open Questions 收敛，TRD 增 §12~§17；
- **2026-11-15（取链源与搜索细节）**：确认 11 条（导入源适用范围上 UI、取链源选择策略、二维健康度、显式全源搜索、去重口径、着色预算、体检分离、更新确认、启停与删除分离、离线可用、**"酷狗"两义命名消歧**）；TRD 扩至 §29。
- **2026-11-16（Android 构建环境打通）**：8 个坑逐个排除 —— SDK 路径含空格（junction 到 <ANDROID_HOME>）、仓库模式冲突、Gradle 9.1→9.5.0、AGP 9.0.1→9.3.1、NDK 28.2 缺（sdkmanager 装 2173MB）、JAVA_HOME 指向非 JDK 根、storage.googleapis.com 被重置（换腾讯镜像）、缺 mss-model.tflite（用 --flavor lite）。产出 app-lite-debug.apk 182MB。
- **2026-11-16（A2/A3：WebView 承载 lx.*）**：纯 JS 版 lx.* 契约 11/11 通过，含自实现 inflate 与 node:zlib **逐字节一致**。真机拿到真实 hash `B3A52A7A958BF0AED0EBFBA2E9A818B7`。踩坑：`LinBridge.channel()` 应为 postMessage；`runJavaScriptReturningResult` 无法解析 Promise（必须 callId + 通道回填）；脚本读 `globalThis.lx` 而非参数。
- **2026-11-16（重大事故：文件截断）**：用「read 全文→替换→write 全文」改 `app.dart`（3773 行），但 `read` 默认只读 2000 行 → 文件被截成 1008 行，路由全丢。靠 `open-source/` 原件恢复。**新增 AGENT.md §4.1 硬规矩：>500 行禁止整文件重写，只用 edit，改完核对行数。**
- **2026-11-16（crypto 桥）**：确认同步语义不可省 → 纯 JS MD5（17/17）+ 宿主 Rust `/lin/crypto` 承 aes/rsa。踩坑：AES `shiftRows` 取错源数组（加密碰巧对、只有解密暴露）；`mixColumns` 逆变换误以为要反向索引；缺 PKCS#7 填充导致 eapi 密文错、上游无限重试。
- **2026-11-16（A-2'：musicSdk 打包进 WebView）**：esbuild alias 替换 Node 模块，**musicSdk 源码零改动**（铁律 8）。304KB IIFE。所有打桩过标准向量：AES-ECB 30/30（含 **FIPS-197 C.1/C.3**）、AES-CBC 12/12、PKCS#7 10/10、SHA 25/25。
- **2026-11-16（A-2' 真机：7 个坑）**：① `assets/lin/musicsdk-shim/` 未注册 pubspec → aes.js 根本没进 APK；② Buffer 必须在 bundle 之前安装（外部 script 先于内联）；③ `AbortSignal.any` 需 Chrome 116+，真机是 104；④ WebView CORS → 用走 Dart 桥的 fetch 覆盖原生 fetch；⑤ `__linBridgeResolve` 与 `__linFetchResolve` 名字不匹配；⑥ 假 Response 缺 `headers.entries()`；⑦ 按 content-type 二选一返回 body，导致 `arrayBuffer()` 为空。
- **2026-11-16（决定性根因：instanceof 跨 realm）**：真机一直 `try max num`，Node 却 4/5 通过。加日志发现 `[LB.from] ArrayBuffer(6316) -> len=0` —— 收到 6316 字节却转换出 0 长度。根因是 `v instanceof ArrayBuffer` 在 vm/WebView **跨 realm 恒为 false** → 走空分支静默返回空 Buffer → `JSON.parse('')` 失败 → `error_code` 缺失 → 无限重试。改四层结构判定后真机 **4/4 平台全部通过**（kg 151 / kw 486 / tx 733 / mg 618ms）。
- **2026-11-16（USB 供网方案）**：手机无 WiFi/流量时，用 `adb reverse` + 本地 HTTP/CONNECT 代理经数据线借电脑网络。`LinRuntime.debugProxyUrl` 为空时零行为。
- **2026-11-16（A-3：双源并列展示）**：真机 `"晴天" => 82 条 / 891ms / 100% 带 sourceTag / 四平台零失败`。关键：`unawaited()` 并发不阻塞酷狗首屏；预算按冷启动实测定 6s（初版 1.5s 导致真机首次搜索必定超时）。
- **2026-11-16（洛林音源升为主导航第 6 页）**：用户定调"不应放在我的界面里，应该是主页面"。改 5 处（tab 定义 + 2 处页面映射 + 底栏 + 侧栏 + 抽屉）+ AppBar 换 ScrollAwareAppBar(tabId)；移除「我的」里 2 处重复卡片。PRD F-026 入口争议正式关闭。
- **2026-11-16（R35：双源改同级并存）**：YG 定调推翻"主源+补足"，改为**酷狗源与洛林源同级**；搜索采用**方案 A**（两源结果并列混排，同曲两源都有就显示两条）。已改 CLAUDE §3、PRD §4.1/4.5/4.7/F-007/F-008/F-026/§10.1、TRD §7.5/§23/§25/§12.4 共 5 份文档 20+ 处；**A4 实现需重写**（现为 fallback，已标记 T-080 需重写）；音源管理页原做法（塞在设置二级）违反 F-026"独立一等公民"与 R17①，需改为独立页 + 三入口。
- **2026-11-15（音源池修正）**：核查发现落雪自定义源合约**只提供 musicUrl/lyric/pic，无 search** → 音源池分"搜索源/取链源"两层，导入源定位为"补足的补足"（⚠️ **该表述已被 R35 废止**，两源同级不再有"补足"层级）；搜索扇出改为**渐进扩大（L0~L3）**（⚠️ **已被 R35 废止**，改为两源并列）；"我喜欢"定为系统歌单；澄清铁律 9（云歌单只读 ≠ 单曲收藏只读）；音质档修正为 128k/320k/flac/flac24bit。
- **2026-11-15（命名与音源池）**：用户可见标签统一改为 **"洛林"**（仅音源管理页写"落雪音源"）；新增 F-026 音源管理（洛林音源池，支持内嵌 + 链接导入自定义源）；版本号确定自 **v0.0.1** 起；删除歌单可勾选同时删除本地文件；TRD 扩至 §25。
- **2026-11-15（账号与开源）**：确认账号与歌单归属模型（落雪成员设备资产、酷狗成员随账号、歌单打账号标签、退出登录不删歌单、纯酷狗歌单转不可用）；确认灰化交互（点击无效 + 原因标签 + 多次点击才引导）；确认状态所有权矩阵、~~主源重试熔断~~（R35 后改为每源独立熔断）、数据生命周期、备份换机、性能预算。**项目确认后续开源** → 整体按 AGPL-3.0 发布，新增 M6 里程碑。TRD 扩至 §21。
- **2026-11-16（T-085 播放取链接线 · Android v0.1.0 收尾）**：洛林条目播放按 `sourceTag` 走洛林源，彻底消除跨源借用。Song 加 `linMusicInfo` 完整 raw 载体；三条主入口（playOnlinePlaylist/Song/resolveAndPlayCurrent）+ 预取/CDN卡死恢复×2/音质切换/删除重建/crossfade/automix 共 10 处全分流；quality 映射 + 跳过酷狗登录门（F-014）；失败灰化+原因标签、不弹窗不跳歌（F-009）。真机红米/Android13：**next 连锁 51→0、酷狗 song/url 3→0、单次点击仅 1 次洛林取链+灰化**。社区源失效（T-081）属生态现状，取链失败是预期。详见 memory/tasks/20261116-T-085。
- **2026-11-16（T-086 冷启动自动加载洛林源 · 修复'洛林歌曲播不了'）**：诊断发现冷启动后 enabledScripts 为空——脚本只在进音源页才 loadScript，点洛林条目必失败「无启用的源」。新增 LuolinSourceBootstrap 挂 runBootstrap 后台加载全部已启用源（内置 asset + 导入目录，按 luolin_source_disabled 过滤），幂等于音源页 _probe；失败文案区分'未配置取链源'与'源失败'。真机 `[LinBoot] 完成：加载 1/1`，点播从'无启用的源'变为真实取链(上游503)。**剩余无法播放是 huibq 上游失效(T-081)生态问题，非代码缺陷**。



## 5. Change Log
| 日期 | 变更 | 影响文档 |
|---|---|---|
| 2026-11-15 | 初始化分区与五项文档 | 全部 |
| 2026-11-15 | 项目改名 **洛林音乐**；定位改为三层架构（内核/治理/表现） | CLAUDE/PRD/TRD |
| 2026-11-15 | 音源策略由"替换"改为"并存"（酷狗主 + 落雪补） | PRD §4.1 |
| 2026-11-15 | 歌单模型定为"单一容器 + 成员级真值分流" | PRD §4.3 / TRD §6 |
| 2026-11-15 | 身份模型定为 Work/Recording/Source copy，候选池挂 Recording | PRD §4.4 / TRD §7.1 |
| 2026-11-15 | 落雪接入定为"vendor 零改动 + alias 注入"，只认 desktop 内核 | TRD §3 / 铁律 8 |
| 2026-11-15 | 新增铁律 8（零改动）、9（数据主权）、10（可逆性） | CLAUDE §6 |
| 2026-11-15 | 新增统一原则（落雪不插手酷狗云）、本地优先播放；新增 F-015~F-020 六项增值功能；任务板扩至 T-029 | PRD §4.6/§4.7/§5；ARD §3 |
| 2026-11-16 | **R35：双源由"主源+补足"改为同级并存**；搜索方案 A（并列混排不去重） | CLAUDE §3/§9；PRD §4.1/4.5/4.7/F-007/F-008/F-026/§10.1；TRD §7.5/§23/§25/§12.4 |
| 2026-11-16 | F-008「自动替换开关」**废止** → 「双源并列展示开关」 | PRD F-008 |
| 2026-11-16 | Android 端接入方案由 QuickJS **改为 WebView 承载**（实测可行且零改源码） | TRD §37.3 |
| 2026-11-16 | 新增 TRD §37 Android 实施方案；新增 T-076~T-085 | TRD §37；ARD §3 |
| 2026-11-16 | **F-026 入口定稿**：洛林音源 = 底部主导航第 6 个 Tab（唯一主入口），废止「我的」卡片与设置二级页 | PRD F-026 |
| 2026-11-16 | AGENT 新增 §4.1 大文件编辑硬规矩（>500 行禁止整文件重写） | AGENT §4.1 |
| 2026-11-16 | **T-085 洛林条目播放取链接线完成**：Song 加 linMusicInfo 载体；三条主入口 + 预取/CDN恢复/音质切换/删除重建/crossfade/automix 全按 sourceTag 分流；失败灰化不跳歌；真机验证 next 连锁 51→0、跨源借用 3→0 | PRD F-014 / TRD §37.2 / ARD T-085 |
| 2026-11-16 | **T-086 冷启动自动加载洛林源**：新增 LuolinSourceBootstrap 挂 runBootstrap，后台加载全部已启用源（此前只有进音源页才 loadScript，导致冷启动点播必失败）；区分'未配置取链源'与'源失败'文案。真机 loaded 1/1 | TRD §22.7 / ARD T-086 |
| 2026-11-17 | **T-087 内置稳定洛林源**：网上检索+逐个真实取链实测，选定星澜/星海/HelloWorld（真酷狗CDN 206/audio/mpeg/MP3魔数）；识别并排除假源 qingliang（固定URL会播错歌，违R-2）；移除失效 huibq(503)；3源内置 assets/lin/sources，真机冷启动加载3/3 | TRD §22.7 / T-081 / ARD T-087 |
| 2026-11-17 | **T-087b 真机播放打通**：用户解锁真机后逐层定位「取链成功但播不出声」——真机 curl QQ 直链 206 可达→定位 Android 明文白名单缺 `qqmusic.qq.com`；network_security_config 放行后 ExoPlayer posUs 1s→8s 持续推进、buffered 64MB、isLoading=false，**洛林歌曲真出声**。另发现 helloworld 直链 ServerTimeout 健康度虚高 88%，真机停用让 xinglan 上位。 | network_security_config / ARD T-087 |
| 2026-11-17 | **v0.3.0 智能导入解析层+匹配层（T-030/T-031 脚本验证）**：import-playlist-parse.mjs(按需动态import落雪songList，真实QQ歌单解析35首)、import-playlist-match.mjs(标题/歌手/时长评分预览报告，5首抽样4精确1缺失/Live版R-2隔离)。TRD §14补实现落点。**UI接入待做**：解析层是Node脚本，真机App需Dart侧给runtime.html加__linSongList桥接后重实现，属下一步。gate-check 4门全绿。 | PRD F-021 / TRD §14 / ARD |
| 2026-11-17 | **工程加固轮（文档/健壮性/测试/门禁）**：①五项文档更新到v3最新实况(PRD/TRD v3、CLAUDE §8、AGENT §14门禁)；②健壮性：探活失败不再记健康度fail(避免样本偏差污染)、候选池加24h TTL+12/500上限+prune；③清理冗余空骨架source-matrix.mjs；④测试：洛林模块从仅状态机5测→18测(状态机7+候选池5+probe6)，probe抽出classify纯函数可测；⑤验收门禁：AGENT §14五道门+toolchain/scripts/gate-check.ps1(纯ASCII无硬编码路径,4门全绿)。全量analyze 0 error。 | 五项文档 / ARD |
| 2026-11-17 | **v0.3.0 智能导入 UI 接入完成（T-030/T-031 端到端）**：YG拍板4点全落地——位置(导入页第三Tab)、解析引擎(entry.js加getPlaylist不改vendor源码+重建bundle+__linSongList桥+Dart解析服务)、落点(新建本地混合歌单/三方原名可改)、源选择(智能推荐默认酷狗有源勾选/全酷狗/全洛林/逐首勾选)。真机：粘贴QQ链接解析晨跑活力站35首、33首酷狗有源、Live版洛林、导入持久化重启可见；修导入后notifier即时刷新。gate-check 4门全绿。 | PRD F-021 / TRD §14 / ARD |
| 2026-11-17 | **治理层持久化+系统歌单+账号模型（T-095/T-052/T-037）**：①LinGovernanceDb存活等级SQLite持久化(schema v1+单向升级+冷启载入+事件驱动保存)；②"我喜欢"系统歌单：洛林成员红心只存本地sys:favorite，**真机验证酷狗云写接口0次(R-1)**、红心实心持久化；③切账号重置本地歌单缓存(洛林成员设备资产跨账号)。flutter analyze 0 error、APK构建安装通过。T-030/T-031智能导入留下一轮。 | PRD §4.11 / TRD §6/§18 / ARD |
| 2026-11-17 | **M3 v0.1.0 功能完成（T-088/T-024）**：健康度改为 LinUrlProbe 内容级探测后才记 OK（坏源不再虚高霸位）；F-015 全源可用性面板落地（独立页 /lin_source_health + 音源页入口，只读展示平台/健康度/实测）。真机验证两源实测 OK、失败如实记 0%。**v0.1.0 三件套（并列搜索+逐条取链+全源面板）全部完成，下一阶段跑 §10.1 量化验收矩阵**。 | TRD §7.5/§7.6 / PRD F-015 / ARD M3 |
| 2026-11-17 | **v0.4.0 StyleLin 视觉精修完成**：新建LinDiscArtwork黑胶唱片(20s/圈匀速旋转+唱针400ms落臂+中心标签，角度纯函数3单测)；FullPlayer加styleLin参数、封面分支优先黑胶、其余全套播放能力100%复用(player_provider)；路由工厂StyleLin→FullPlayer(styleLin:true)。真机洛林播放页显示黑胶唱片+唱针、切换不中断；gate-check 4门全绿(新增lin_disc单测)。v0.4.0完整收口。 | PRD F-022 / TRD §31 / ARD T-033 |
| 2026-11-17 | **F-027 音源治理可视化面板（T-096）**：洛林音源页加"音源治理"入口→LinGovernancePage，可视化三模块——音源池(源卡/平台能力chips/启停开关/成功率)、健康度(10个源×平台组合成功率/连败/熔断/待验证,最差在前)、候选池(Recording分组/副本/评分/来源/清理过期)。补只读快照接口(CandidatePool.snapshot/LuolinSourceService.healthSnapshot,不触发putIfAbsent污染)。严守R-2不自动切源,只可视化+受控启停/清理。真机三模块全验证、gate-check 4门全绿。 | PRD F-027 / ARD T-096 |
| 2026-11-18 | **C方案：自动智能切源（用户无感）**：YG定调候选池/音源池要自动匹配最优候选、智能切换。实现_resolveLinUrl失败→_trySwitchCandidate(候选池评分≥80同曲同版本强候选逐个重试)+LinCandidateDiscovery跨源findMusic主动发现(并发5平台总超时6s)+_LinPlayResult.switchedSong无感替换元数据。R-2精确化:跨平台同曲=同实体允许切,Live/翻唱仍禁。PRD/TRD§38+6单测+真机discover发现成功+门禁4门全绿。 | PRD F-012 / TRD §38 |
| 2026-11-19 | **安卓端打磨10项全做完**：F-013来源标签全链路(列表+MD3/AM播放页)、F-017取链诊断(trace+详情弹窗+更多菜单入口)、F-018偏移自学习(LyricOffsetLearner按Recording)、F-003云歌单另存、F-008双源展示开关、F-009下架引导、F-016一键体检汇总、F-011健康度统计、F-014账号兜底(洛林跳过登录门)、F-019智能预取(已有,文档确认)。PRD功能总表16项状态同步。全量634单测+门禁4门全绿、真机冒烟无崩溃。 | PRD F-003~F-019 |
| 2026-11-19 | 引入第三方工具 rust-anything：克隆到open-source/rust-anything(只读)，提取skill方法论(SKILL.md+whole-app.md+LICENSE,字节一致)到toolchain/tools/rust-anything，附来源/许可证说明。MIT。未接入构建、未改业务代码。门禁4门全绿。 | open-source/rust-anything / toolchain/tools/rust-anything |
| 2026-11-19 | **安卓端Rust全量迁移开工**：常驻测试子区testing/android-rust-full-migration；克隆flutter_rust_bridge到open-source+提取toolchain；清理无用产物275MB；工具链FRB2.13+rust-anything1.5.1+rustc1.100；ADR001-006；front door(rust/app)编译+replay通过(PORT分配/404/CORS)；unit-001(kugou_server) gate 135 passed；unit-002(SongMatch纯函数)迁Rust，18/18 cases逐字节一致(修复İ小写+double.toString差异)。门禁4门全绿。 | MAP.md / DECISIONS.md |
| 2026-11-19 | **Rust迁移Wave1全单元完成**：front door wire 6单元(001 kugou_server/002 normalize+sim/003 pick_best/004 candidate_pool/005 probe分类/006 lyric_timeline)，各带kill switch；每单元Dart录ground truth+Rust严格diff逐字节一致(共11迁移单测+135 kugou测试)；CLI子命令全验证。剩余UI层(Rust GUI选型)、平台服务、JS内核资产(违反零改动)、cutover需YG定。门禁4门全绿。 | MAP.md / replay-final.md |
| 2026-11-25 | **Rust迁移Wave2：Android原生View+Rust JNI架构验证**：ADR-007(终点修订为Rust core+Kotlin原生View薄壳,supersede纯Rust)/008(JS内核不动)/009(双跑kill switch)。Rust core JNI crate 7函数导出、cargo-ndk交叉编译libluolin_core.so arm64(2.7MB,llvm-nm验证7符号)、Android原生View POC(LuolinCore.kt+MainActivity展示6单元)、桌面core测试OK、门禁4门全绿。运行时串测待gradlew环境。 | MAP.md Wave2 / android-poc |
| 2026-11-25 | **Wave2 APK编译实证**：解决Gradle官方源超时→复用缓存Gradle9.5+腾讯镜像；AGP9内置Kotlin需移除kotlin-android插件；POC APK BUILD SUCCESSFUL(3.9MB,含lib/arm64-v8a/libluolin_core.so+LuolinCore类)。Kotlin→JNI→Rust链路每环实证完成；真机装机待设备adb在线。门禁4门全绿。 | MAP.md Wave2 / android-poc |
| 2026-11-26 | **Wave3a UI迁移**：ADR-010分批方案(3a导航壳→3b列表→3c治理→3d播放→3e其余)；Kotlin原生6主tab导航壳MainActivity；DiscoverView经JNI调Rust normalize+similarity、LinSourceView调qualityRank+probe(真实UI页→Rust链路)；APK BUILD SUCCESSFUL；门禁4门全绿。真机装机待设备在线。 | MAP.md Wave3a / android-poc |
| 2026-11-26 | **Wave3b/c/d/e 一次性完成**：通用RustListView组件+15个Kotlin页面类(列表/治理/播放/其余)，每页经JNI调Rust core，Kotlin只渲染。6主tab接入。APK编译成功+装机验证(本地音乐tab normalize、我的tab qualityRank真机正确无崩溃)。注:页面为骨架(示例数据),完整业务数据/交互待逐页填充。门禁4门全绿。 | MAP.md Wave3 / android-poc |
| 2026-11-26 | **ADR-011 UI零改动+Rust逻辑迁移**（YG指正抛弃UI测试无意义）：flutter-ui-preserved原样复制Flutter工程，583/585 dart md5一致仅2处改动(main.dart FRB初始化+两函数切Rust)；FRB桥接+8单元暴露+.so编译+lib 0error+kill switch双跑。完整APK打包受环境构建性能限制未完成。commit 89acc57已push。 | ADR-011 |
| 2026-11-27 | **R38 Rust迁移实测结论**：原项目+A vs Rust载体+A 真机对比流畅度差不多→Rust逻辑对性能无独立贡献（卡顿主因WebView耦合层，已被A方案缓解）。YG决策：主线方向不变、Rust资产保留备用不归档、A方案已并入正式代码。R38记入决策索引。 | R38 / memory/decisions |
| 2026-11-27 | **UI交互流畅度打磨**：搜索输入改条件setState(只在空/非空+结果态边界重建,建议态连续输入不重建整页,消除IME卡顿源)；切歌next/previous加350ms防抖(防快速连点并发取链)。analyze 0 error+APK构建装机无崩溃。分析 but 未改:搜索页顶层watch(上游设计)、洛林歌词走酷狗、黑胶Map引用比较(非问题)。 | memory/tasks/20261127-ui-interaction-polish.md |
| 2026-11-28 | **UI交互打磨第二天(极端操作竞态)**：搜索提交防重(_searchInFlight同词忽略,防连点并发洛林WebView+酷狗API)；洛林结果串词竞态修复(_currentLinQuery归属校验,旧词晚到丢弃)。analyze 0 error+APK构建装机无崩溃。 | memory/tasks/20261128-ui-interaction-race-fix.md |
| 2026-11-28 | **修复黑胶转速快1000倍bug**：_onTick用微秒dt除毫秒周期(16000µs/20000ms=0.8圈/帧)。改为微秒→毫秒换算+抽linDiscAngleDelta纯函数+3条回归单测(20s/圈)。副作用正面:消除每帧角度大跳变重绘,改善播放页流畅度。analyze 0 error+单测全过+APK装机。 | memory/errors/20261128-lin-disc-speed-unit-bug.md |
| 2026-11-28 | **修复双源同曲同时显示播放态bug**：播放态只用id判断,两源同曲hash相同致两条都亮。Song加isSameIdentity(id+sourceTag双比较,守住R35两源独立条目),两处UI改用+3条回归单测。analyze 0 error+单测全过+APK装机。 | memory/errors/20261128-dual-source-play-state-bug.md |
| 2026-11-28 | **修复洛林搜索结果封面单音符问题**：entry.js加getPic导出(只re-export vendor),重建bundle同步host;runtime.html __linPic优先调bundle平台getPic+字段兼容(audioId=albumAudioId);search_page搜索后并发补封面(限12条)。真机搜索晴天88条全显示真实专辑封面。 | memory/tasks/20261128-lin-cover-getpic-fix.md |
| 2026-11-28 | **搜索结果改双源分段**：每个类型子页(歌曲/专辑/歌手/歌单/歌词)顶部加酷狗源/洛林源分段,不再混排。歌曲页洛林源显示_linResults(带徽章+getPic封面),其余类型诚实提示不支持。YG常驻规则:主项目推进同步Rust测试项目(本轮已同步search_page)。真机切换验证完美,两项目0 error+门禁全绿。 | memory/tasks/20261128-search-dual-source-segment.md |
| 2026-11-28 | **落雪搜索能力盘点+歌单搜索接入**：查证vendor确认歌曲(musicSearch)+歌单(songList.search)全平台支持,专辑/歌手仅getInfo无关键词搜索。接入歌单搜索(entry.js导出→bundle→runtime桥→Dart服务→歌单子页洛林面板),真机搜qingtian返回35条歌单。常驻规则:本轮同步5文件到Rust测试载体。两项目0 error+门禁。 | memory/tasks/20261128-lx-search-capabilities.md |
| 2026-11-18 | **C方案补齐三项**：①其余4处播放路径(含音质切换)接入switchedSong,切源成功元数据全路径更新 ②_discovered改时间戳节流(10min,失败可立即重发现) ③URL跨会话持久化(LinGovernanceDb v1→v2加lin_url_cache表+TTL25min,resolve前查缓存/成功写缓存)。另修Tab测试期望(补lin_sources第6导航,R37遗留测试债)。真机DB升级成功app存活、findMusic发现同曲候选。全量单测全绿(632)、门禁4门全绿。 | TRD §38 |
| 2026-11-18 | **三实验+深度优化收口**：①内核对照(MD5一致,差异在请求层+源自更新)②播放页(封面getPic补取真机验证生效、歌词触控opaque+ValueNotifier叠加层根治响应慢)③性能(源加载串行2.6s→并发、删歌词调试)。**源自更新机制**:LinSourceUpdater冷启动后台拉官方URL缓存,下次启动优先加载(真机fish/xinghai2均'使用在线缓存版')。gate-check 4门全绿。 | testing/test-reports/20261118-three-experiments.md |
| 2026-11-17 | **社区源批量实测+晴天播放修复**：15个URL实测筛出2个可用源(fish_music/星海新版,各3/3首可播)内置为fish.js/xinghai2.js；晴天播放四层根因全修(冷启动时序ready/音质映射+按源质量降级/预算4→8s/可用源不足)。真机via fish 6869ms返回flac直链、错误条消失。batch-probe脚本+实测报告。gate-check 4门全绿。 | testing/test-reports/20261117-community-sources-batch-test.md |
| 2026-11-17 | **v0.4.0 播放页风格系统+F-025歌词两级确认（方式二骨架）**：ThemeProvider bool→PlayerStyle(md3/am/lin)三值枚举+旧bool单向迁移；设置页三风格卡(含洛林)；路由工厂StyleLin复用MD3占位、切换不中断；歌词两级确认(twoStepSeek)接入AppleLyricsView+LyricsView双组件(单击选中+行尾播放按钮+暂停跟随+无障碍)。真机三风格切换持久化player_style=lin验证通过；gate-check 4门全绿。StyleLin视觉/动效下一轮精修。 | PRD F-022/F-025 / TRD §31/§32 |
| 2026-11-17 | **§10.1 量化验收首轮（T-089）**：20首×3平台×3源=180次真实取链，洛林侧覆盖61.7%(111/180)、成功P95=3765ms；M1b并列命中率真机100%达标、M4/M5红线零违反；**M1完整判定缺酷狗源(本环境无)、M2a P95未达标(超时6s偏激进+社区源延迟)**。tx低覆盖20%经复测确认为人机验证/限流瞬时问题非能力缺失。报告 testing/test-reports/20261117-P1-source-matrix.md。 | PRD §10.1 / ARD M3 |
| 2026-11-17 | **§10.1 验收补充（T-089 续，全四项）**：①M2a 用 v2 修正脚本(probe口径对齐+全量明细+dispatch/probe分列)重跑，纯取链P50 854ms/P95 5417ms，未达标根因是社区源「快而不稳」(xinglan超时17次/xinghai 0次)，真修法是并发抢答(TRD §7.3)；②M1 真机双源补测：搜春泥酷狗+洛林83条同屏、点洛林条目真出声；③M3 人工抽检1例0%误配；④M2b 精确首帧1524ms(未达800ms，CDN首包缓冲所致)。M4/M5 零违反。报告已更新。 | PRD §10.1 / ARD M3 |
| 2026-11-17 | **混合歌单UI+候选池接入（T-093/T-094）**：独立LocalPlaylistPage(不侵入favorites God object)，新建/从队列添加/播放/删除；真机TestMix重启后113首其中洛林83首——验证单一容器+成员级真值分流+完整快照持久化(PRD §4.3)。搜索结果两两归候选池(同身份+同variant)，播放失败灰化标签显示'另有N个同曲候选源'但**只提示不自动切换(R-2)**。 | PRD §4.3/F-002/F-005 / ARD |
| 2026-11-17 | **T-090/091/092 三项优化落地（治验收未达标根因）**：A并发抢答(resolve上限3并发/先探测通过者胜，真机943ms胜出不再等慢源)；B巡检闭环(24h待验证标记+冷启探活+失效不删数据)；C预取TTL(25min过期重取)。真机全验证通过、播放posUs持续推进。文档TRD §7.3/§22.7、PRD F-019 已回写。 | TRD/PRD/ARD |
| 2026-11-17 | **T-012 保活状态机落地（治理层核心）**：TRD §7.1b补细A/B/C/D判定；LinAliveStateMachine(取链结果+候选池驱动迁移、C级10min冷却、L3绑定直达A、broadcast事件流、levelCounts统计)；接入_resolveLinUrl(成功/失败迁移、silent预取不改状态)；全源面板加保活分布条。5个单测全通过(A/B/C迁移+variant隔离+冷却)，真机点3首洛林→面板显示B关注3首(单源缺冗余判B，逻辑正确)。严守只标注不删数据不换源(R-2/R-5)。 | PRD F-004 / TRD §7.1b / ARD T-012 |
| 2026-11-17 | **T-093 修正：混合歌单改到"我的收藏"（用户无感）**：按YG反馈，混合歌单不该在洛林音源页(那是设置心智)，应和普通歌单一起在"我的收藏→我创建的歌单"。本地Playlist混入_createdPlaylists、id用local:前缀、_isCreated未登录也显示；点进去PlaylistPage加localSongs参数走本地跳过云端(实测playlist/tracks调用0次)。移除音源页特殊入口。真机TestMix出现在歌单列表、点开标准歌单页113首。 | PRD F-002 / ARD T-093 |
| 2026-11-17 | **安卓基础强化（T-013/T-011 + P95复测）**：①混合歌单仓储 LocalPlaylistRepository(单一容器+成员级真值分流+完整Song快照+schema单向升级，R-1不写云)；②候选池 CandidatePool(L1身份recordingId+variant隔离+TRD7.1评分+阈值60/80)；③真机并发取链P95复测 P50=346ms/P95=919ms/0失败(16样本)，较串行提速5.9倍，M2a达标。均testing区、可逆。 | PRD §4.3/§4.4 / TRD §6/§7.1 / ARD |

## 6. 已知偏差与风险（需修正）

### 6.1 已关闭
- ~~根目录无 `.git`~~ → GitHub `LuolinMusic`（私有）已建并推送，HEAD `13ab8bc`。
- ~~工具链缺口~~ → Flutter 3.50 装于 `<FLUTTER_HOME>`，构建脚本已封装（T-019）。
- ~~Android 无法构建~~ → Gradle 9.5.0 / AGP 9.3.1 / NDK 28.2 全部就位，APK 182MB 可装可跑。
- ~~洛林音源藏在设置二级页~~ → 已提升为主导航第 6 页（T-084）。

### 6.2 仍存在（按紧迫度）
1. **社区源大面积失效（阻塞真实取链）**：6 个候选源仅 haitangw 在线且 VIP 曲 201。这不是缺陷而是生态现状 —— 需建立"源可用性巡检 + 用户导入引导"闭环，不能指望内置源长期有效。
2. ~~**洛林条目播放取链未接（T-085）**~~ → ✅ **已解决（2026-11-16）**：按 `sourceTag` 全链路分流到洛林源，真机验证 0 跨源借用、0 next 连锁。见 T-085a/b/c。
3. **open-source 只读不彻底**：目录可写（仅文件带 ReadOnly），靠纪律约束。建议加 ACL 或校验脚本。
4. **两端能力不对等**：md3Music 28 个业务模块 vs EchoMusic 功能集不同 → PRD 需补"跨端共有 / 单端独有"矩阵。
5. **磁盘余量**：E 盘偏紧，双端构建 + SDK 占用 15~20GB。
6. **`enabled` 参数告警**：`luolin_source_pool_page.dart:48` 的 `enabled` 由持久化逻辑覆写，静态分析报 unused，属**故意保留**，勿误删。

### 6.3 测试与门禁（2026-12-04 ~ 12-05 工程收口）

- **全量测试失败数 56 → 0**：5410 通过 / 29 跳过 / 0 失败，耗时约 3 分钟。
- **门禁升级为 5 门**（`toolchain/scripts/gate-check.ps1`，约 222s）：新增 Gate 5 全量测试；
  `-Fast` 可只跑前 4 门（约 40s）。细则与已知失败清单规则见 AGENT.md §14.1/§14.2。
- **真缺陷修掉 7 个**（都不是「改测试凑绿」）：
  1. 重置设置漏删 `player_style` 键 → 重置后播放器风格不还原；
  2. 三处 `TextField` 未接统一右键/长按菜单（local_playlist / source_pool / settings）；
  3. 频谱恢复期重复重绑 → 原生 `start` 打 3 发（resumed→inactive 也走恢复）；
  4. 7 个测试假对象缺 `linFailureOf` → `SongListItem` 整页 build 崩（NoSuchMethodError）；
  5. 扫描菜单新增「只扫描指定文件夹」后 `SwitchListTile` 不再唯一；
  6. 收听统计落库（sqflite 事务锁 10s 定时器）泄漏到下一用例 → 偶发 `!timersPending`；
  7. 更新结果文件的独占锁用例用固定 `Start-Sleep` 持锁，负载过冲会超出服务 2.1s 重试预算。
- **flaky 已定性并修掉**（不再靠清单兜底）：`full_player_landscape_controls` 的随机失败真因是上条 6，
  修复后该文件 8/8 连跑绿；`desktop_lyric_service_permission` 的无输出失败真因是 `showToast` 的
  fluttertoast 通道缺实现、异常丢进异步 zone，已按项目既有做法 mock 该通道，15/15 连跑绿。

### 6.4 v0.1.0 正式发布（2026-12-11）

| 项 | 值 |
|---|---|
| 版本 | `versionName=0.1.0` / `versionCode=100`（重起算，避开上游 54） |
| 产物 | `LuolinMusic-0.1.0-lite.apk` 52.0MB（arm64/armeabi-v7a/x86_64） |
| 签名 | 新增 `main-code/android/luolin-release.jks`（RSA 4096 / 36500 天），`apksigner` 验证 v2 通过，证书 CN=Luolin Music |
| 密钥管理 | `key.properties` 与 `*.jks` 均在 `.gitignore`；本地另备份于 `backup/private-sensitive/signing/`（**需自行离线再备份一份**） |
| Release | https://github.com/zymaicode/LuolinMusic/releases/tag/v0.1.0 |
| 仓库 | 私有 → **公开**（AGPL-3.0）；公开前用 `git-filter-repo` 重写历史：作者邮箱改 `zymaicode@users.noreply.github.com`、历史中真实内网 IP 脱敏 |

**设备安装提醒**：现装调试包为 versionCode 54 + debug 签名，与本正式包签名不同，系统会拒绝覆盖；
需先卸载（**会清除本地数据**：歌单、导入源、设置）。这是用户决策项，不在发布流程里自动执行。

## 7. Next Steps（下一会话从这里接）

### P0 立即（Android 收尾）
1. ~~**T-085 洛林条目播放取链**~~ → ✅ **已完成**；~~**T-024 全源面板 F-015**~~ → ✅ **已完成**。
   **§10.1 验收已全部跑完（T-089，20261117-P1-source-matrix.md）**：180次真实取链+真机补测四项。M1b(并列100%)/M3(抽检0%误配)/M4/M5(红线零违反)达标；M1覆盖61.7%、M2a取链P95=5.4s、M2b首帧1.52s未达标（均社区源生态+网络，非代码缺陷）。
   ~~并发抢答(T-090)/巡检闭环(T-091)/预取TTL(T-092)~~ → ✅ **三项已全做完**（真机验证：并发943ms胜出、冷启巡检、TTL防过期）。
   **v0.2.0 安卓核心已全部完成**（混合歌单 T-013 ✅ / 候选池 T-011 ✅ / P95复测 ✅ / 并发抢答 T-090 ✅）；混合歌单已按 YG 要求改到"我的收藏"、用户无感。
   **下一阶段（待 YG 定，见下）**：v0.2.0 收尾项（保活状态机/落雪系统歌单/账号模型）或 v0.3.0 智能导入。
2. **搜索页端到端点击验证**：上次 `adb shell input tap` 反复落到登录页，
   应改用 `uiautomator dump` 取精确坐标后再验证一次。
3. **来源分段标题（可选）**：当前用徽章标源；是否再加「酷狗结果 / 洛林结果」分段待定。

### P1 短期（v0.2.0 收尾 / 治理层深化）
4. ~~T-081 社区源巡检闭环~~ ✅ 已完成(T-091)；剩余：用户导入引导 UI。
5. ~~T-011 治理层候选池~~ ✅ 已完成(T-011/T-094 内存版)。**候选池无需 SQLite 持久化**：TRD §6/§281 明确「候选池可重建、不入库」，属设计决定非欠账（原「剩余：SQLite 持久化(T-058)」为误标，T-058 实为「SQLite 单写者 + 歌单 revision CAS + 导入串行」）。
6. ~~T-012 保活状态机~~ ✅ **已完成（2026-11-17，见任务板 T-012 与变更日志）**：`lin_alive_state_machine.dart:42` C级10min冷却、`:57-84` A/B/C/D 迁移、`:100` 持久化恢复；`lin_alive_state_machine_test.dart` 通过。原「治理层核心未做」为过时表述，已修正。
7. ~~T-052 "我喜欢"系统歌单~~ ✅ 已完成（2026-11-17 红心本地化 + 2026-12-02 详情页合并显示补完）。
8. **T-037 账号模型与数据归属**（owner_account / outbox 按账号隔离）。
9. T-038 灰化原因标签 + 多次点击引导（F-009）；T-048 队列恢复重验；T-057 音频层兼容。

### P2 中期
10. T-009/T-014 Windows 端（EchoMusic）—— 用户此前倾向先做安卓，Windows 排在后面。
11. T-013/T-015 混合歌单 + outbox。
12. ~~T-012 保活状态机~~ → ✅ 已在 P1 完成，本条为重复项，删除待办语义。

### 会话交接提示
- **构建命令**见 `toolchain/scripts/build-android.ps1`；关键环境变量：`ANDROID_HOME=<ANDROID_HOME>`、
  `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`、`JAVA_HOME=C:\Program Files\Java\latest\jdk-21`。
- **调试网络**：手机无网时用 `node toolchain/scripts/usb-net-proxy.mjs` + `adb reverse tcp:18080 tcp:18080`
  + `--dart-define=LUOLIN_PROXY=http://127.0.0.1:18080`。
- **路由**：`--dart-define=LUOLIN_ROUTE=/lin_selfcheck` 直进自检页（11 步），`/lin_sources` 直进音源页。
| 2026-11-29 | **洛林专辑/歌手/歌词二次加工聚合**：从歌曲搜索结果(_linResults)按albumId聚合专辑、按singer聚合歌手、歌词复用歌曲结果,UI标注'洛林聚合'且说明覆盖受搜索词限制。零额外WebView请求。同步Rust载体,两项目0 error+APK装机。 | memory/tasks/20261129-lin-aggregation-search.md |
| 2026-11-29 | **修复R-1红线漏洞**：洛林歌可经'添加到歌单'写入酷狗云端歌单(收藏路径早已防护但此入口漏了)。showAddToPlaylistDialog入口+addSongToPlaylist写入函数双拦截sourceTag非空歌,toast提示仅支持本地。同步Rust载体,analyze 0 error+APK装机。 | memory/errors/20261129-r1-add-to-cloud-playlist-leak.md |
| 2026-11-29 | **主线代码归位 main-code**：修正执行偏差——此前所有实际代码在 testing/android-host/md3Music（事实主线），main-code/ 空置。整体迁移到 main-code/：601 文件 git rename 保留历史，android 脚手架/test/third_party/kugou_api_server 同步入库(2873项暂存)，生成物排除。verify pub get+analyze 0 error+APK构建成功。gate-check/TRD/AGENT/Rust子区路径全部同步。常驻规则更新：主项目=main-code/。 | CLAUDE §5 / ARD |
| 2026-11-29 | **修复音源治理不生效**：真机定位两个断点——①探活失败完全不记健康度(违反TRD §7.5),needsRevalidation永远true面板不变;②巡检只冷启动一次无周期。修复:probeSource多样本策略(3条任一通过即OK,全失败才recordFail)+15分钟周期巡检定时器+3条健康度单测。真机确认周期巡检启动。同步Rust载体。 | memory/errors/20261129-governance-not-effective.md |
| 2026-11-29 | **治理智能调度+可视化增强**：对照TRD §7.2发现原实现只按successRate静态排序。新增LinDispatchScheduler(贝叶斯平滑健康度×失败惩罚×新鲜度衰减×熔断归零),candidatesFor接入动态评分+决策历史;治理面板新增'调度决策'区块(选中源/分数/原因/次优)+健康度'距上次成功'。9单测全过,两项目0error,同步Rust载体。 | memory/tasks/20261129-governance-scheduling-visual.md |
| 2026-11-29 | **洛林音源页可视化改造**：按YG确认的融合版(B主体+A健康矩阵+趋势曲线)落地。新增lin_source_visualization.dart(健康仪表/统计条/CustomPainter趋势曲线/平台矩阵/逐歌候选池),数据层加健康历史序列+候选池逐歌详情。冷启动空态优化。同步Rust载体,两项目0error+单测过+APK装机。 | memory/tasks/20261129-lin-source-page-visualization.md |
| 2026-11-29 | **洛林音源页可视化真机对齐**：用户质问'和HTML一样吗'后自查真机,发现平台矩阵只有kg/趋势空白/芯片溢出/健康分被拉低。修正:平台矩阵用声明能力(5平台含未探测'—')、巡检覆盖全部10源×平台、CustomPainter改纯widget柱状趋势、芯片Row防溢出。真机截图确认布局正常+数据填充。教训记入memory。 | memory/lessons/20261129-html-prototype-vs-flutter-reality.md |
| 2026-11-29 | **HTML设计一比一还原+趋势历史持久化**：YG要求一比一还原否则HTML白设计。恢复CustomPainter真曲线(渐变面积+折线+圆点,RepaintBoundary隔离)、平台矩阵填满5平台、新增治理库v3 health_history表持久化趋势历史(真机验证重启载入10条)、巡检覆盖全10源×平台。TRD §7.5补充历史持久化区分。两项目0error+门禁全绿+同步Rust。 | memory/tasks/20261129-html-1to1-restoration.md |
| 2026-11-30 | **顶部健康板块精修**：YG反馈粗糙。CustomPainter 270°渐变弧环替代小进度圈、hasData中性空态(不再红色焦虑)、统计条改圆角容器+柔和分隔线、渐变卡片背景。真机截图确认精致,两项目0error+门禁全绿+同步Rust。 | memory/tasks/20261130-top-health-panel-polish.md |
| 2026-11-30 | **洛林音源页一键探测按钮**：标题右侧雷达按钮,点击探测所有源×平台(复用probeSource更新健康度)+本地URL缓存表(Range探测存活),带进度回调+完成snackbar汇总。DB加getAllCachedUrls。R-5只读不删。两项目0error+门禁全绿+同步Rust。 | memory/tasks/20261130-probe-all-button.md |
| 2026-12-02 | **A: 修复探活「搜索无结果」+ 查明真实根因**：真机取证推翻旧假设（中文词/冷启动超时均不成立）。真实原因=源脚本自身不可用（xinghai2 令牌服务失败、fish/tx 超时、fish/wy try max num），旧代码把 `{ok:false,error}` 误判为空结果且丢弃错误。修：打印原始回包、多关键词回退、音质对齐 `_bestQualityFor`、超时即 break。真机验证健康度出数据（fish 60% kw/kg/mg=100,tx/wy=0；xinghai2 0%）。 | memory/errors/20261130-probe-search-empty-unresolved.md |
| 2026-12-02 | **B: ARD 文档一致性修正**：①P1#6「T-012 保活状态机未做」过时 → 代码 `lin_alive_state_machine.dart:42/:57-84/:100` + 单测已存在，改为已完成；②P1#5「候选池待 SQLite 持久化(T-058)」为误标 → TRD §6/§281 明确候选池可重建不入库，T-058 实为「SQLite 单写者+revision CAS+导入串行」；③P2 编号重复(7,8,9)与重复 T-012 条目已清理。 | ARD §7 |
| 2026-12-02 | **P0-2 真机点击漂移根治**：`adb shell input tap 810 2200` 每次落到错误页面。改用 `uiautomator dump` 解析 content-desc+bounds 取精确中心点（洛林音源 Tab 实际为 `[720,2149][900,2174]` → (810,2162)，y 偏 38px 即根因）。MIUI 会打印 theme_config 异常堆栈但 xml 仍生成可用。 | 本文 §7 会话交接 |
| 2026-12-02 | **C: T-052「我喜欢」补完（详情页合并显示）**：审计发现红心已本地化(sys:favorite)但 PRD §4.11 要求的「UI 合并显示」缺失——云端歌单详情只返回酷狗成员。修：`_linFavSongs` 在云端加载**之前**读本地(断网/未登录也能显示,R-5)、`_rebuildDisplaySongs` 合并为混合基表、计数含洛林、云端失败时 `_error` 不与内容同时呈现。真机验证：洛林歌「晴天[洛林·KG]」出现在「我喜欢」列表且红心已亮。新增6单测。 | memory/tasks/20261202-t052-favorite-merge.md |