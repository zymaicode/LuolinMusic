# TRD.md — 技术需求文档

> 版本：v3（工程加固版）｜更新：2026-11-17
> v3 变更：新增保活状态机(§7.1b)、混合歌单、系统歌单、智能预取、并发抢答的正式记录；工程加固与测试门禁提升。

## 1. 技术基础与既有事实（已核实）
| 项 | 结论 |
|---|---|
| Android 宿主 | md3Music = Flutter + **内嵌 Rust HTTP 服务**：`lib/services/kugou_server.dart` 经 FFI 加载 `libkugou_server.so`（Rust + tiny_http），符号 `start_server(port, data_dir)` / `stop_server` / `is_server_running`，随机端口，UI 侧 `KugouEndpoints.baseUrl = http://127.0.0.1:<port>`，含自动重连 |
| Windows 宿主 | EchoMusic = Electron 43 + Vue 3.5 + TS；**插件体系已有音频源解析器接口** `src/renderer/plugins/audioSource.ts`（`position: before-catalog / after-catalog / final-fallback`） |
| 落雪音源 | 两端均位于 `utils/musicSdk/`，结构一致；desktop 88 文件 / mobile 80；共同 79 个中相同 47、差异 32（**主要是文件组织漂移，非能力差**）；desktop 为超集 |
| 落雪依赖面 | `utils/request`(52) / `utils/index`(31) / `utils/message`(7) / `@renderer/store`(1) + node builtin(crypto/zlib/dns) + crypto-js |
| 落雪对外 API | **无音源 API**。`src/main/modules/openApi` 仅为播放器状态订阅的本地 HTTP 服务（直播用） |
| 酷狗歌单 | **云对象**：写接口 `/playlist/add、del、update`、`/playlist/tracks/add、del、sort`、`/playlist/sort`、`/playlist/pic/upload`、`/import/playlist`；成员身份 = `fileId`；带乐观锁 `totalVer / sort / isPri` |
| md3 已有双轨先例 | `Song.isLocallyFavorited`（区别于云端"我喜欢"）、`LocalFavoritesRepository`（与云端隔离）、`Song.isOnline/isCloud/remoteType/remoteSourceId`、`Playlist.isLocal`（预留） |
| md3 已有恢复骨架 | `playback_recovery_budget` / `playback_stall_policy` / `audio_source_load_deadline` / `playback_error_event_gate` / `playback_recovery_flight` |
| md3 已有匹配原语 | `song_match_provider` / `song_query_matcher` |
| EchoMusic 缺口 | **无本地歌单层**（playlist.ts 全为云接口）；有 `ImportPlaylistDialog.vue` 可复用 |

## 2. 总体架构
```
┌─────────────── 表现层（酷狗概念版，尽量零改动）───────────────┐
│ Android: md3Music(Flutter)          Windows: EchoMusic(Electron) │
└───────┬──────────────────────────────────────┬────────────────┘
        │ Dart 直接调用（进程内）                │ 插件 audioSource(final-fallback)
        │ ＋ HTTP(127.0.0.1:随机端口) 供跨进程   │
┌───────┴──────────────────────────────────────┴────────────────┐
│              治理层（自研）：本地 HTTP 侧车/内嵌服务            │
│  /lx/search  /lx/url  /lx/lyric  /lx/detail  /lx/health         │
│  │                                                             │
│  │  ★ Android 已落地形态（决策 R36）：                          │
│  │    LuolinSourceService（并列取链 + 二维健康度 + 独立熔断）    │
│  │    LuolinSearchService（双源并列搜索）                       │
│  │    两者均为 Dart 类，不强依赖 HTTP                            │
│  ├ 候选池 + 置信度匹配 + 存活等级                               │
│  ├ 探测预算调度（P0~P3）+ 源级限速 + 熔断                       │
│  ├ 健康度统计（source_health / song_health）                    │
│  └ local-first outbox（云操作重试队列）                         │
└───────────────────────────┬────────────────────────────────────┘
                            │ 进程内 JS 桥（Android）
                            │ alias 注入（零改动）
┌───────────────────────────┴────────────────────────────────────┐
│ 内核层                                                          │
│  Windows: vendor/lx-kernel-desktop（落雪 musicSdk 原文，Node）  │
│  Android: 隐藏 WebView 内 musicsdk.bundle.js（同一份源码，R36） │
└────────────────────────────────────────────────────────────────┘
```

## 3. 落雪内核接入方案（铁律 8：零改动 + 适配）
### 3.1 形态
- **vendor 落雪 musicSdk 原文到 `main-code/vendor/lx-kernel-desktop/`，一字不改**（附 LICENSE/NOTICE/来源说明，Apache-2.0）。
- **差异全部由 `main-code/lx-adapter/` 承担**，通过打包期 **alias** 把依赖指到适配实现。
- **不留 patch 清单**：上游更新 = 覆盖 vendor 目录；适配层签名若失配则**编译期报错**。
- **只认 desktop 内核**（超集、Node 语义、shim 面干净）。adapter 暴露配置 `kernel: 'desktop' | 'mobile'`，为将来切换预留，当前固定 `desktop`。

### 3.2 必须提供的适配模块（shim 清单）
| 上游依赖 | 我们的实现 | 要点 |
|---|---|---|
| `utils/request.js` | `lx-adapter/src/request.ts` | 导出 `httpFetch / cancelHttp / http / httpGet / httpPost / http_jsonp / checkUrl`；**保留取消能力**（探测预算必需）与**代理支持**；`checkUrl` 用 deflateRaw 计算签名头，**必须支持 raw deflate** |
| `utils/index.ts` | `lx-adapter/src/format.ts` | 仅需 `formatPlayTime / decodeName / sizeFormate / formatSinger` 等纯函数；`decodeName` 原实现依赖 `window.DOMParser`，改用实体解码 |
| `utils/message.ts` | `lx-adapter/src/message.ts` | 纯字符串常量，原样复制 |
| `@renderer/store` | `lx-adapter/src/store.ts` | 注入代理配置；其余空实现 |
| polyfill | `lx-adapter/src/polyfill.ts` | `zlib.deflateRaw`→pako（raw deflate）、`crypto`/`node:crypto`→crypto-js 或 Rust 桥、`dns`→空实现、`Buffer`→buffer |

### 3.3 运行时宿主
| 端 | 宿主 | 说明 |
|---|---|---|
| Windows | **Node**（EchoMusic 主进程 + 独立 child_process） | 零 shim 成本；child_process 隔离崩溃、可单独重启 |
| Android | **隐藏 WebView 承载**（webview_flutter） | ~~原定 Rust 侧车内嵌 QuickJS~~（2026-11-16 改，决策 R36）。WebView 能直接跑通第三方落雪脚本，**musicSdk 源码零改动**（铁律 8）；CORS 由 Dart 侧 fetch 桥绕开。详见 §37 |

### 3.4 待实测假设（P1 首要任务）
- **kg hash 是否跨接口通用**：LX kg 走 `gateway.kugou.com/v3/album_audio/audio`（传 hashs），md3 走 `/song/url`（传 hash）。
- 若通用 → 落雪 kg 与酷狗概念版**身份直接互通**，候选池对 kg 零匹配成本，并可反向利用搜索结果。
- 验证方法：同曲比对两端返回的 hash（热/冷/无损/VIP/翻唱各取一）。

## 4. 治理层对外契约

> **实现现状（2026-11-16，决策 R36）**：下表是**跨进程/跨语言**场景的稳定契约
> （Windows 宿主必需，Android 供外部工具与调试用）。
> Android 端治理层已落成为 **Dart 类**（`LuolinSourceService` / `LuolinSearchService`），
> 在 Flutter 进程内直接调用，**不经过这层 HTTP**；但语义与下表一一对应，新增能力须两边同步。

```http
POST /lx/search   { source, keyword, page, limit }        → { list: Song[] }
POST /lx/url      { source, songmid, hash, quality }     → { url, quality, bitrate, expireAt }
POST /lx/lyric    { source, songmid, hash }              → { lrc, trc? }
POST /lx/detail   { source, ids[] }                      → { list: Detail[] }
GET  /lx/health                                         → { sources: SourceHealth[] }
POST /lx/health/reset
```
错误体统一：`{ code: NET|AUTH|RISK|RATE|SRV|GONE|RIGHT, message, retryable }`

## 5. 统一失败分类（一套 taxonomy 服务三个消费者）
| 类别 | 判定 | outbox 行为 | 计入源健康度 | UI 标签 |
|---|---|---|---|---|
| `NET` | 连接失败/超时 | 退避重试 | ✅ | 网络异常 |
| `AUTH` | 401 / token 失效 | **暂停队列** | ❌ | 需重新登录 |
| `RISK` | 20028 / 风控 | 暂停 + 冷却 ≥30min | ✅ 强降权 | 需完成验证 |
| `RATE` | 429 / 限流 | 长退避 | ✅ 降权 | 稍后再试 |
| `SRV` | 5xx | 退避重试 | ⚠️ 轻微 | 服务异常 |
| `GONE` | 404 / 下架 / 成员已移除 | 不重试 | ✅ 强降权 | 已下架 / 已移除 |
| `RIGHT` | 无版权 / 需更高权益 | **不重试** | ❌ **不计** | 需要会员 |
> `RIGHT` 不计入源健康度：否则会把"正常但需付费"的源误判为坏源，形成"越少用→越判不稳→更不用"的恶性循环。`RIGHT` 是**权益类信号**，只影响该源该条的展示标注，不计入源健康度降权。

## 6. 数据模型（本地 SQLite）
```sql
-- 歌单成员（混合容器；成员级真值分流）
playlist_member(
  uid TEXT PRIMARY KEY,        -- source:源内id
  playlist_id TEXT,
  source TEXT,                 -- kugou | luoxue
  lx_source TEXT,              -- 落雪内部源 kg/kw/tx/wy/mg/bd / user_api
  songmid TEXT, hash TEXT, file_id TEXT,
  snapshot_json TEXT,          -- 标题/歌手/专辑/时长/码率（必存完整快照）
  anchor_uid TEXT,             -- 落雪成员的插入锚点（云成员 uid）
  order_idx INTEGER,
  alive_level TEXT,            -- A|B|C|D
  l3_bound_json TEXT,          -- 用户确认绑定（最高置信度，必须同步）
  revision INTEGER, updated_at INTEGER, device_id TEXT,
  deleted INTEGER DEFAULT 0    -- 墓碑（防删除复活，必须同步）
);

-- 候选池（可重建，不同步）
candidate(
  id INTEGER PRIMARY KEY, member_uid TEXT,
  source TEXT, lx_source TEXT, songmid TEXT, hash TEXT,
  quality TEXT,               -- ★ 与 hash 一一对应（同一首歌 4 音质 = 4 个 hash）
  score INTEGER, verified_at INTEGER, expires_at INTEGER,
  UNIQUE(member_uid, source, lx_source, hash)
);

-- 源健康度（滑动窗口聚合）
source_health(
  source TEXT, lx_source TEXT, window_start INTEGER,
  ok INTEGER, fail INTEGER, p95_ms INTEGER,
  fail_403 INTEGER, fail_404 INTEGER, fail_sign INTEGER, fail_risk INTEGER,
  consecutive_fail INTEGER, circuit_state TEXT
);

-- 探测账本（防重复探测 + 冷却）
probe_ledger(member_uid TEXT, source TEXT, last_probe_at INTEGER, result TEXT);

-- 云操作队列（local-first outbox）
cloud_op(
  id INTEGER PRIMARY KEY, playlist_id TEXT,
  op TEXT, payload_json TEXT, op_key TEXT UNIQUE,
  state TEXT,                  -- pending|doing|done|failed_permanent|paused
  attempts INTEGER, next_at INTEGER, last_error TEXT, created_at INTEGER
);
```

## 7. 关键算法
### 7.1 候选置信度评分（挂在 Recording 上）
| 信号 | 分 |
|---|---|
| 标题规范化后完全相等 | +40 |
| 歌手集合有交集 | +25 |
| 时长差 ≤3s | +20（3~8s +8；**>8s 否决**） |
| 专辑名相同 | +10 |
| 码率/格式不低于原成员 | +5 |
| 已有 L3 用户绑定 | =100（直接命中） |
| hash 完全相同（同源同音质） | 直接命中，跳过评分 |
阈值：**≥80 静默采用 / 60~79 询问 / <60 不采用**。

### 7.1b 保活状态机（T-012，PRD F-004，2026-11-17 补细）
> 成员级（每条落雪歌曲）存活等级，输入=取链结果+候选池+健康度，输出=等级+迁移事件。纯 Dart 逻辑、可单测、可逆。

| 等级 | 判定 | UI 表现 |
|---|---|---|
| A 稳定 | 当前源可播 且 候选池同 Recording 有效副本 ≥2 | 正常播放，无角标 |
| B 需关注 | 当前源取链失败，但候选池/另一源有 ≥80 分可播实体 | 灰化+角标，不打扰，不自动切换 |
| C 已失联 | 全源找不到可播实体（候选池空或全失败） | 灰化保留，**绝不删除**（R-5）|
| D 待确认 | 有 60~79 分疑似候选 | 不打断提示，用户确认后转 L3 绑定 |

**迁移规则**：
- 取链成功 → A（若候选≥2）或保持当前；候选不足降 B。
- 取链失败 → 查候选池：有≥80分可播→B；有60~79→D；都无→C。
- C→B/A：用户重新取链成功或巡检探活恢复时升级。
- **任何迁移都不删除成员/不自动换源**（R-2/R-4/R-5）；状态只驱动 UI 标注与引导。
- 冷却：C 级成员探活间隔 ≥10min（与源熔断冷却对齐），避免反复探测打扰。

**落点**：`lib/services/lin/lin_alive_state_machine.dart`（独立服务）；事件由 player_provider 取链结果 + CandidatePool 驱动；等级写入成员级 Map（key=Song.id），全源面板/列表徽章读取展示。

### 7.2 探测预算调度（健康度驱动）
```
优先级 = 播放紧迫度 × 上次失败 × 源健康度 ÷ 冷却时间
```
| 级别 | 触发 | 预算 |
|---|---|---|
| P0 | 正在播放 / 用户显式点击 | 800ms 硬超时 |
| P1 | 搜索结果（top 10~20 预探测，暂定） | 后台 |
| P2 | 歌单页当前视口成员 | 后台低优先级 |
| P3 | 歌单定期巡检（读取"双源并列展示开关"状态，关闭则降频） | 空闲限速 |
叠加**源级限速（QPS/并发）**——健康度决定"该不该探"，限速决定"现在能不能探"，两者正交。

> **预算口径修正（R30，实测）**：`800ms` 只适用于**起播**（拿到 URL 后加载首帧），**不适用于取链**。
> 实测单源取链 1745~1894ms。现行口径：**单次尝试 3.5s / 整体 6s**，起播 ≤800ms。

### 7.3 保活三级再生
```
① 同源重试（换 hash/码率/接口）       目标 <300ms
② 跨源重建（L1 身份 + 置信度评分）    目标 <800ms
③ 人工确认（一次确认 → 写 L3 永久绑定）
```
身份分层：L0 ISRC/fileId/指纹 → L1 标题+歌手+专辑+时长 → L2 标题+歌手 → L3 用户确认。

**同平台多源并发抢答（2026-11-17，T-022，治 M2a）**：
- 同 platform 的多个取链源（内置+导入）**并发 dispatch**（并发上限 3），首个「内容级探测通过」者获胜，其余**取消**（`LinRuntime` 的 callId 通道保证并发不串扰，已核实 :257-275）。
- 取消：胜出后对在途 dispatch 调用 `Completer` 完成空结果或忽略回传（JS 侧 lx.request 由宿主代理可 cancelHttp；WebView 侧以 callId 丢弃回包）。
- **只在同一platform内抢答**，不跨平台借用（跨平台映射返回试听片段，R-2 已废止）。
- 收益：串行「快但常超时的源」拖累 P95（实测 xinglan 超时17次）→ 并发后慢源不阻塞快源，P95 目标 ≤3s。
- 落点：`luolin_source_service.dart` 的 `resolve()`（Android）、`url-resolver.mjs`（sidecar 侧已有雏形）。

### 7.4 local-first + outbox
- 本地立即生效（乐观 UI），`cloud_op` 入队后台消费。
- **幂等**：按"不幂等"设计，重试前先 GET 校验是否已生效（verify-before-retry）；op 支持**折叠**（add 后 del 净效果为零）。
- **本地意图遮蔽云端视图**：`渲染 = 云端快照 − 本地待删 + 本地待加`，op 确认前本地意图优先。
- **刹车**：退避 1s/5s/30s/5m/30m，上限 **6 次**；`AUTH`/`RISK` 立即全局暂停；`403` 直接永久失败；超限标 `failed_permanent` 并在歌单页显示"云同步待处理"。

### 7.5 双源独立熔断（同级并存下的健康度隔离）
> 语义变更（2026-11-16，决策 R35）：两源**同级**，不存在"主源优先、失败才补足"。
> 本节从"主源重试"改为"每源独立熔断"，核心要求是**故障隔离**。

- **每源独立计数**：健康键为 `provider|platform`（二维），某源失败只累加该源。
- 熔断：单源连续失败 ≥3 次且在 10 分钟窗口内 → **该源**熔断；自动**半开**（下个会话先探一次）。
- **隔离保证（红线级）**：一源熔断**不得**影响另一源的展示与取链。熔断源条目灰化标注，另一源条目照常可播。
- 不因熔断而**隐藏**条目：仍展示并标"该源暂时不可用"，用户点按可重试触发半开探测。
- 熔断按"源"维护而非"账号"，但 `AUTH`/`RISK` 类失败会同时暂停 outbox（账号态是全局的）。
- 目的：让用户始终看到两源的真实状态，而不是"某源消失"或"另一源偷偷顶上"。
- **健康度记账口径修正（2026-11-17，实测倒逼）**：`recordOk()` 不能在"源脚本返回 URL"时就记——
  helloworld 源曾因此虚高到 88%（拿到 URL 但链接 ServerTimeout，ExoPlayer 播放卡死）。
  改为：resolve 拿到 URL 后必须经 `LinUrlProbe` 内容级探测（Range 请求校验 200/206 + audio/*），
  **探测通过才 recordOk**，探测失败按 `NET` 记 recordFail 并继续尝试下一个候选源。
  这样坏源会自然降权直至熔断，不再霸占首选位；同时兼作 F-015 面板的可用性数据源。

#### 健康趋势历史的持久化（2026-11-29，R38后细化）
> 与 §6「健康度可重建不入库」的区分：当前健康度（成功率/连败/熔断）仍是可重建的内存态，不入库；
> 但**趋势历史序列**（近12次成功率观测值）是支撑可视化曲线的时间序列数据，重建需长期巡检累积，
> 故单独持久化到 `lin_governance.db` 的 `health_history` 表（schema v3，hkey=scriptId|platform，rates=逗号分隔序列）。
> 每次巡检探活后追加一条，冷启动恢复。这样趋势曲线跨会话累积、随使用自然成形，不违反「当前健康度可重建」。
### 7.6 取链结果的内容级校验（新增，实测倒逼）
> 实测教训：`HTTP 200 + audio/mpeg` 不代表可播放。跨平台映射可能只返回**试听片段**。

| 校验 | 规则 | 失败处置 |
|---|---|---|
| 状态 | HTTP 200/206 | 计 `NET`/`GONE` |
| 类型 | `content-type` 含 audio/* 或视频容器 | 视为无效候选 |
| **时长** | 解析音频帧算真实时长；`|实际 − 歌曲时长| ≤ 5s` | **判为试听/截断，不采用** |
| 完整性 | `content-length` 与实际下载字节一致（抽样可 Range 探测） | 截断则重试或换源 |
| 可 seek | 支持 `Range` 返回 206 | 不支持则标记不可拖动 |

**Android 侧轻量探测（LinUrlProbe）**：取链返回 URL 后、记健康度前，用 `package:http` 发一次
`Range: bytes=0-1023` GET（超时 5s），校验 `200/206` + `content-type` 含 `audio/` 或视频容器。
复用点：① 健康度记账（TRD §7.5）② F-015 全源可用性面板的逐源探测。不下载完整音频（省流量），
完整时长/非静音校验（L3）仍由专门的内容校验流程负责，探测层只做 L1+L2 快速判定。

**取链规则**：用户点了哪条，就只用该条所属源取链。**同 Platform 内**多脚本可并发；**不跨平台借用**（跨平台映射如 kg→酷我 CDN 常见返回试听片段，需额外时长校验，且属于替换语义，已废止）。

**校验分级（R31）**：
| 级别 | 手段 | 备注 |
|---|---|---|
| L1 | HTTP 200/206 + content-type | 最弱，**会假阳性**（试听片段也满足） |
| L2 | 帧级解析算真实时长，与歌曲时长差 ≤5s | 中 |
| **L3** | **解码为 PCM**：校验时长/声道/采样率 + RMS/峰值/非静音占比 | **当前采用**（`mpg123-decoder`，测试区依赖） |
| L4 | 真实设备出声 | 需交互式会话，CI/无头环境不可得 |


## 8. 音质映射（禁止虚标）
| LX 档位 | 展示 | 红线 |
|---|---|---|
| `flac` / `flac24bit` | 无损 | 仅此两档可标"无损"（落雪实际档位名） |
| `320k` | 320k | 不得显示为无损 |
| `128k` | 128k | 不得显示为 320k |

## 9. 同步设计（F-010）
| 同步 | 内容 | 备注 |
|---|---|---|
| ✅ | 落雪成员（快照 + anchorUid + order） | 体量小 |
| ✅ | L3 用户确认绑定 | **最贵资产，丢了两端要重确认** |
| ✅ | 墓碑 `deleted` | 否则"删了又回来" |
| ❌ | 候选池缓存 | 可重建 |
| ❌ | 健康度统计 | 各端网络环境不同，同步会污染 |
结构必须含 `revision / updatedAt / deleted / deviceId`；冲突合并 = union by uid + updatedAt 取新 + 墓碑优先。载体待定（倾向 Git 仓库：有历史可回滚）。

## 10. 目录规划（合铁律）
```
testing/lx-adapter/                   ← P1/P2 验证期，此处跑通
main-code/vendor/lx-kernel-desktop/   ← 落雪 musicSdk 原文（零改动，附 LICENSE/NOTICE）
main-code/lx-adapter/                 ← 适配层（shim + alias 配置）
main-code/governance/                 ← 候选池/健康度/探测调度
```

## 11. 风险
| 风险 | 影响 | 对策 |
|---|---|---|
| 会员领取接口是命门（20028 滑块/改版） | 酷狗源大面积不可用 | 洛林源**始终并列可用**，不依赖酷狗存活（F-014 纯洛林模式） |
| 跨源误配 | 听到错的歌 | 阈值 + 时长否决 + 预热验证；只保"同一实体" |
| Android God object（player_provider.dart 357KB / full_player.dart 279KB） | 改动风险 | 只在恢复骨架处动，禁止深入内部 |
| shim 契约漂移 | 编译失败 | 显式失败设计；上游变更登记 |
| 账号风控（本产品请求过多） | 波及用户真实账号 | 限速 + 熔断 + 刹车 + 全局预算 |
| ~~QuickJS polyfill 不全~~ → **WebView 缺 Web API** | 部分源失败 | 已实测：真机 WebView 104 缺 `AbortSignal.any`(需116+)；已加垫片。清单见 §37.6 |
| 磁盘/工具链（Flutter 未安装；剩余 23.1GB） | 构建受阻 | 先装 Flutter SDK；预留磁盘或换盘 |

---

## 12. 播放页并存架构（F-022 / F-025）
### 12.1 现状（已核实）
- md3 已有两套播放页 + 开关：`use_am_style_player`（`theme_provider.dart:22/383`，`settings_repository.dart:34`，`onboarding_page.dart:660-670` 首启选择）→ `FullPlayer`(MD3) / `FullPlayerAm`(AM)。
- → 本项目不新建机制，把"二选一布尔"升级为**枚举 + 工厂 + 注册表**。

### 12.2 目标结构
```
enum PlayerStyle { md3, am, lin }
PlayerStyleRegistry.resolve(style) -> Widget   // 只返回视图
```
**硬约束**：
1. 所有风格共用同一 `player_provider`（357KB，播放逻辑唯一真值），风格只实现视图层。
2. 允许播放中切换；切换时短暂屏蔽切歌竞争态。
3. 偏好项需逐项声明归属（共享 / 各风格独立）。现状先例：副行显示范围共享；平衡行换行 AM/MD 各自独立。
4. 删除布尔开关，迁移时读旧 key 映射到枚举（`use_am_style_player=true → am`）。

### 12.3 歌词行选中播放（F-025）状态机
```
following(自动跟随) ──用户滚动/点行──> userBrowsing(暂停跟随, 豁免5s回弹)
   ↑                                        │
   │                              单击某行 ──> lineSelected(显示播放按钮)
   │                                        │
   └────点击播放/恢复跟随────────────────────┘
   取消：点空白 / 滚走 / 3~5s 超时 → 回到 userBrowsing
```
- seek 出口唯一：复用现有 `onSeek(lines[i].startTime)`（`apple_lyrics_view.dart:3024/3053`；MD3 页 `lyrics_view.dart:721`）。
- 逐字取该行**首字** startTime；逐行取行首。
- seek 失败 → 回退"重起播到该位置"。
- 设置项：`点即跳` / `选中确认`（默认后者）。

### 12.4 状态所有权矩阵（防三套页面各写一份）
| 状态 | 唯一所有者 | 说明 |
|---|---|---|
| 播放/暂停/进度/队列/当前条目所属源 | `player_provider` | 已有逻辑，禁止复制到页面 |
| 歌词当前行索引 | 歌词组件（由进度派生） | 派生状态，不上提 |
| 跟随/浏览/选中行（F-025 状态机） | 歌词组件局部 | 切页面重置可接受 |
| 时间轴 offset（F-018） | 治理层（按 Recording 持久化） | 跨页面/跨会话复用 |
| 风格偏好（辉光/模糊/行距…） | 逐项声明共享或各风格独立 | 现状：副行范围共享、平衡行换行各自独立 |
规则：**新增风格不得新增全局状态**，只能读 provider + 自身局部状态。

## 13. 统一操作引擎（F-023 / F-024）
### 13.1 一套原子操作，三个入口
```
        ┌─ MCP tools（stdio / HTTP）→ Claude / Cursor / Codex
ops ────┼─ 本地 HTTP API → 自定义客户端
        └─ 指令 DSL（网页 AI 生成 JSON）→ 粘贴执行
```
原子操作集（白名单）：`playlist.list / get / create / rename / merge / dedupe / sort / add_tracks / remove_tracks / move_track / filter`；`search`；`match_track`；`health.report`；`playback.control`。
**禁止**：任何写云端（酷狗）的原子操作不入引擎——引擎只操作洛林本地真值。

### 13.2 安全模型
| 项 | 要求 |
|---|---|
| 绑定 | 仅 `127.0.0.1`，禁 `0.0.0.0` |
| 鉴权 | token（启动生成，UI 可见） |
| 分级 | 读 / 写 / 删；删除需二次确认 |
| 默认 | **dry-run 只出 diff**，显式确认才落库 |
| 回滚 | 每次执行生成 `batch_id`，可按 batch 撤销 |
| 审计 | `audit_log` 记录：来源(mcp/http/dsl)、操作、目标、diff、结果、时间 |
| 风控 | 引擎内操作不触发跨源探测；跨源行为另走限速 |

### 13.3 指令 DSL（网页 AI 用）
```json
{ "version": 1, "intent": "merge_playlists",
  "ops": [ { "op": "merge", "sources": ["歌单A", "歌单B"], "target": "合并结果", "dedupe": true } ] }
```
- **用歌单名不用内部 id**；名称→id 由引擎解析，重名拒绝并提示（不猜）。
- 大歌单：提供 `export_context`（名称/数量/前 N 首摘要）与分片指令。
- 规则文档需可直接粘贴给网页 AI（短、无歧义、含示例与错误处理）。

## 14. 智能歌单导入（F-021）
### 14.1 链路
```
粘贴任意文本
 ① 归一：抽 URL（多 URL 取首个）、去 emoji/文案、跟跳短链
 ② 平台识别：复用落雪内核 regExps.listDetailLink（tx/wy 各有两条）
 ③ 拉曲目：调用内核 songList（kg/kw/tx/wy/mg/bd）
 ④ 匹配：候选池置信度（≥80 自动 / 60~79 询问 / <60 不收）
 ⑤ 预览报告 → 选落点 → 导入
```
### 14.2 落点三选
`仅本地洛林歌单` / `尽可能上酷狗云` / `混合（默认，仅高置信上云）`
### 14.3 约束
- 全程限速（并入全局令牌桶）、分批、**可中断续跑**（`import_job` 记录进度）。
- 去重按 **L1 身份**（非 uid），避免换源后重复。
- 报告需给出：可上云 M / 仅落雪 K / 找不到 X，并可对失败项重试。
- 不自动加封面（跨平台 CDN 可能防盗链）。

**实现落点（2026-11-17，T-030/T-031）**：
- 解析层 `testing/lx-adapter/import-playlist-parse.mjs`：输入归一 → 平台识别(tx/wy/kw/kg) → **按需动态 import**
  对应 songList（静态 import 全部会被无关平台的缺失依赖拖垮）→ getListDetail → 归一曲目列表。
- 匹配层 `testing/lx-adapter/import-playlist-match.mjs`：对每首用落雪搜索取候选 → 标题/歌手/时长评分
  （≥80 精确 / 60~79 疑似 / <60 缺失）→ 预览报告。**只读不写入**（导入落点由调用方决定）。
- 真实验证：QQ 歌单「晨跑活力站」解析 35 首；5 首抽样匹配 4 精确 + 1 缺失（Live 版正确排除，R-2）。
- 当前为脚本层验证；UI 向导接入待后续。

**UI 接入决策（2026-11-17，YG 拍板 4 点）**：
1. **位置**：现有 `ImportPlaylistPage`（"我的收藏→导入外部歌单"）加第三个 Tab「洛林链接」，零新入口、用户无感。
2. **解析引擎**：`entry.js` re-export `sources[p].songList.getListDetail`（不改 vendor 源码）→ 重建 bundle → `runtime.html` 加 `window.__linSongList` 桥（仿 `__linSearch`）→ `LinRuntime` 加 Dart 方法。WebView 跑落雪 songList。
3. **落点**：新建本地混合歌单（LocalPlaylistRepository），默认名 = 三方分享的歌单 `info.name`，用户可改。不写云（R-1）。
4. **源选择三模式**：解析后逐首探测酷狗有无可播源——酷狗有则默认勾酷狗、无则勾洛林；UI 支持「全酷狗 / 全落雪 / 按歌曲勾选」。默认值只是预选，用户可改（不违反 R-4 不代用户决定）。

## 15. 歌词格式来源矩阵
| 源 | 逐字格式 | 落地方式 |
|---|---|---|
| kg（酷狗） | **KRC** | `kg/lyric.js case 'krc'` |
| tx（QQ音乐） | **QRC** | `tx/qrcDecode.js`（原 C++ 插件 1:1 移植的纯 JS） |
| wy（网易云） | **YRC** | `wy/lyric.js parse(body.yrc, ...)` |
| kw / mg / bd | LRC | 逐行兜底 |
| 酷狗概念版自有 | KRC | 酷狗源直取 |
> 结论：**逐字歌词不构成技术阻塞**；COMPARISON 中"第 7 项依赖 QRC"的疑问已解除。

## 16. 数据模型补充
```sql
import_job(id, raw_text, platform, playlist_ref, state, total, matched_cloud, lx_only, missing, created_at, finished_at)
audit_log(id, source/*mcp|http|dsl*/, op, target, diff_json, result, created_at, batch_id)
ai_batch(id, created_at, reverted_at, note)
```

## 17. 独占输出/直通模式的格式回退（待选，对应 T-023）
| 方案 | 做法 | 代价 | 风险 |
|---|---|---|---|
| A. 切源即退出独占 | 切源前释放设备，切完按新流格式重配 | 有一次设备重配（可能 100~300ms 静音） | 体验有断点，但最稳 |
| B. 格式协商失败才退出 | 先试保持独占，失败再回退 | 失败路径不可控 | 可能无声且无提示 |
| C. 独占仅用于本地/无损源 | 在线流（尤其 128k/320k mp3）不进独占通路 | 落雪源永远走普通通路 | 音质上限受限，但稳定 |
> 倾向 **A**（显式、可提示、可度量）；B 的失败不可控，C 会削弱主打能力。

---

## 18. 账号模型与数据归属
### 18.1 字段
```sql
-- 歌单与成员增加归属
playlist(id, name, owner_account, created_at, ...)      -- owner_account: local:guest | kg:<uid>
playlist_member(uid, playlist_id, source, account_hint, ...)
cloud_op(id, account_id, ...)                            -- ★ 队列必须按账号隔离
```
### 18.2 关键规则
1. **落雪成员 = 设备资产**（`account_hint = null`）；**酷狗成员 = 账号资产**（`account_hint = kg:<uid>`）。
2. 账号切换时：
   - 其他账号的歌单默认隐藏（设置可开"显示其他账号歌单（只读）"）
   - 含落雪成员的歌单仍可播；酷狗成员灰化 + 原因标签"需登录账号X"
   - **纯酷狗歌单**转"不可用"，不自动删除
3. **同名歌单**：以 `owner_account` 区分；任何按名称解析的指令（MCP/DSL）遇重名**拒绝并提示**，禁止猜测。
4. **按账号隔离 outbox**：切换账号时暂停原账号队列、切换队列；恢复登录后继续。否则会把 A 的操作写到 B 的歌单。
5. **云端缓存失效**：账号切换必须清理/隔离 `FavoriteListsCache` 一类云端缓存，避免 A 的云歌单显示给 B。
6. **接管（adopt）**：把歌单 `owner_account` 改为当前账号；酷狗成员清空待重匹配，落雪成员保留。用于"换账号后想继续用别人留下的歌单"。
7. **双端同步**：同步载荷必须带 `account_id`；仅同步同账号的歌单，游客歌单跟随设备；跨账号不合并。

#### 18.3 实现状态（2026-12-03，T-037）
| 规则 | 实现 |
|---|---|
| 歌单归属 `owner_account` | ✅ `Playlist.ownerAccount`；`local:guest`=设备资产（**任何账号可见**）、`kg:<uid>`=账号资产。老数据缺省为 guest，升级不隐藏不丢歌单 |
| 账号切换隐藏他人歌单 | ✅ `LocalPlaylistRepository.loadAll()` 按可见性过滤；`showOtherAccounts` 开关可放开（只读场景） |
| **不得丢他人歌单** | ✅ 内部增删改一律用 `_fullList()`（完整表），只有 UI 读 `loadAll()`（过滤视图）。7 条单测含专门回归用例 |
| 落雪成员=设备资产 | ✅ 已由 `sys:favorite` 与 guest 归属保证 |
| 云端缓存失效 | ✅ 切账号调 `FavoriteListsCache.clearAll()`（云歌单/专辑/歌手/歌单歌曲快照全清） |
| 接管 adopt | ✅ `LocalPlaylistRepository.adopt(id)` 只改归属不动成员 |
| 酷狗成员切换后灰化 + 「需登录账号X」标签 | ⏳ **未实现**（需 UI 层按成员级 account_hint 标注，属后续） |
| 双端同步带 account_id | ⏳ 未做（F-010 未启动） |

#### 7.4.1 实现状态（2026-12-03，T-015）
| 规则 | 实现 |
|---|---|
| 本地立即生效 + 云操作入队 | ✅ 收藏/取消收藏失败不再丢弃：`CloudOutbox.enqueue`（本地状态照常更新） |
| 幂等（同向去重） | ✅ 同 (account,listId,songId) 同向只保留一条 |
| 折叠（add 后 del 净效果为零） | ✅ 反向操作互相抵消并双双撤销 |
| 退避 1s/5s/30s/5m/30m，上限 6 次 | ✅ `CloudOutboxPolicy`（单测锁定序列与放弃点） |
| 403 永久失败；AUTH/RISK 全局暂停 | ✅ 两者均入 `failed_permanent`；AUTH/RISK 额外置 `paused` 使 `due()` 返回空 |
| 按账号隔离 | ✅ 队列带 `accountId`，只消费当前账号 |
| UI 显示「云同步待处理」+ 重试 | ✅ 我的收藏页顶部提示条（待处理/失败条数 + 重试按钮） |
| verify-before-retry（重试前 GET 校验） | ⏳ 未实现：当前靠「同向去重 + 折叠」避免重复写入；上游 `playlistTracksAdd` 对已存在曲目为幂等添加，实测风险低。留作后续加固 |

## 19. 数据生命周期（清理 / 备份）
### 19.1 清理策略（防半年后爆炸）
| 表 | 保留 | 触发 |
|---|---|---|
| `candidate` | `expires_at` 过期即删 | 每次启动 + 每日 |
| `source_health` | 最近 **14 天**滑窗 | 每日 compaction |
| `probe_ledger` | 最近 **7 天** | 每日 |
| `audit_log` | 最近 **2000 条** | 写入时裁剪 |
| `import_job` | 最近 **50 条** | 写入时裁剪 |
| `cloud_op` | 完成 30 天后删除 | 每日 |
- **SQLite 总体积上限 50MB**：超限先 compaction，仍超限则在设置页提示并允许用户清理历史。
### 19.2 备份与换机（与同步不同）
- 导出**备份包**：成员（含快照/L3 绑定/anchor）、歌单元数据、结构版本号、偏好。
- 导入时执行**结构版本迁移**（v1→v2…），迁移失败不覆盖现有数据。
- 不含候选缓存与健康度（可重建）；不含账号凭据。

### 19.2 实现状态（2026-12-03，T-039）
| 表 | 保留 | 实现 |
|---|---|---|
| `candidate` | 过期即删 | ✅ `CandidatePool.prune()`（内存态，24h TTL） |
| `source_health` | 滑窗 | ✅ `health_history` 每键只留最近 12 条 |
| `audit_log` | 上限 | ✅ `lin_source_audit` 环形 200 条（写入时裁剪） |
| `cloud_op` | 完成 30 天 | ✅ `CloudOutbox.compact()`（完成即删；永久失败留 30 天） |
| 歌曲×源黑名单 | 到期失效 | ✅ `LinSourceBlocklist.purgeExpired()`（屏蔽到期 / 30 天无更新的冷条目） |
| 统一清扫入口 | — | ✅ `LinDataLifecycle.sweep()`：启动延迟 25s 一次 + 每日一次；只清可重建数据，**不删用户歌单**（R-5） |
| 50MB 预算 | — | ⚠️ 只做**观测与告警**（`storageBudgetBytes`），不做强制删除 |
### 19.3 分级压缩（2026-12-03，T-039 强化）
上一版只**告警**不动作，且体积统计本身是坏的死代码（见下）。本版补齐实际压缩。

| 级别 | 触发 | 动作 |
|---|---|---|
| 0 | 未超预算 | 不压缩 |
| 1 | 超 50MB | 审计裁到 100 条、黑名单裁到 200、成员归属裁到 200、outbox 压缩 |
| 2 | 级别 1 后仍超 | 审计裁到 20、黑名单裁到 50、成员归属裁到 50 |

**绝不触碰（用户资产，R-5）**：`lin_source_registry`（用户导入的音源）、`cloud_outbox` 待处理项（未落地的用户意图）、任何歌单/收藏。
级别 2 后仍超预算 → **只记录日志，不再删**（剩下的都是用户资产）。

> **已修复的真 bug**：旧 `_measureOwnBytes` 对 StringList 键调 `prefs.getString()` 抛 `TypeError`，
> 被外层 catch 吞掉 → `ownBytes` 恒为 0 → `overBudget` 永远 false。即「超预算告警」从未生效过。
> 现改用 `prefs.get()` 按实际类型统计，并由单测锁定。
## 20. 性能预算（数值待实测校准）
| 指标 | 目标 |
|---|---|
| Android 冷启动 → 首页可交互 | ≤1.5s |
| 点播 → 首帧 | ≤300ms（已定） |
| 失败再生 | ≤800ms 硬超时（已定） |
| 逐字歌词渲染 | 稳定 60fps；120Hz 设备不掉帧 |
| SQLite 体积 | ≤50MB |
| 低端机降级 | 自动降为逐行歌词（复用 `lyricEcoMode`）+ 关闭逐字高光 |

## 21. 开源发布要求（项目确定开源）
- **许可证**：md3Music(AGPL-3.0) + EchoMusic(GPL-3.0) + LX(Apache-2.0) 混合 → 整体按 **AGPL-3.0** 发布（GPLv3 与 AGPLv3 可组合，整体按 AGPL 分发；vendor 目录保留各自 LICENSE/NOTICE 与来源）。
- **仓库**：单仓 monorepo（Android / Windows / vendor / adapter / governance）+ 根 LICENSE + NOTICE + 各第三方声明。
- **提交纪律**：不得提交敏感信息（token、账号、私人歌单、内网地址、本机绝对路径）；发布前跑脱敏检查脚本。
- **社区文档**：README（是什么/怎么构建/许可证）、CONTRIBUTING、FAQ（"为什么有落雪标签""会不会影响我的酷狗账号"）。
- **发版检查清单**（toolchain 脚本）：LICENSE/NOTICE 完整、vendor 未被修改、源码可获取方式已提供、无敏感信息。

---

## 22. 洛林音源池（F-026）
### 22.1 抽象
```
SourceProvider {
  id: string                 // 内置: kg/kw/tx/wy/mg/bd；导入: user:<hash>
  kind: builtin | imported
  meta: { name, author, version, apiVersion, qualities[], updateUrl? }
  trust: builtin | imported | marketplace
  enabled: bool; weight: int
  search(q, page, limit) / getUrl(song, quality) / getLyric(song) / getDetail(ids)
}
```
- 对外统一叫"洛林源"；落雪（LX）只作为**内核供应商**出现在技术文档与音源管理页说明中。
- 内部枚举 `source = kugou | lin`；`lin` 下再分具体 provider id。

### 22.2 内置源
- 由 vendor 的落雪内核提供（kg/kw/tx/wy/mg/bd），通过适配层暴露为统一契约。
- 默认全部启用；权重默认按历史健康度。

### 22.3 导入源（第三方 JS 脚本）
| 项 | 规则 |
|---|---|
| 导入方式 | URL（落雪音源链接）／本地文件；导入前校验结构 |
| 执行环境 | 隔离运行时（**Android: 隐藏 WebView**（R36）；Windows: 独立 worker/child_process），**无文件系统、无原生桥、无宿主 API**。网络一律经 Dart/主进程桥代发 |
| 网络 | 仅允许 HTTPS 出站，走宿主的请求代理（可审计、可限速），禁止访问 127.0.0.1 与内网段 |
| 元信息 | 必须声明 `apiVersion`；缺失或低于最低版本则拒绝并提示 |
| 沙箱宽限期 | 单次调用超时（如 10s）+ 内存上限 + 调用频率上限，超限熔断 |
| 更新 | 保留 `updateUrl`；失效时可一键重拉；更新前后对比 `apiVersion` 与脚本 hash |
| 删除 | 删除源与其缓存；已下载媒体不受影响 |
| 审计 | 导入/更新/删除写 `audit_log` |

#### 22.3.1 实现状态（2026-12-03，T-045 落地）
| TRD §22.3 要求 | 实现 |
|---|---|
| 导入前校验结构 | ✅ `LinSourceValidator.validate()`：必须以 `/*` 开头、块注释 4000 字符内闭合、必须有 `@name`、字段按 24/36/56/1024/36 截断、体积上限 4MB、算 SHA-256 |
| 元信息必须声明 apiVersion | ❌ **已废止**：§22.4 更正为「上游不存在该字段」，故不校验 |
| 运行时可用性 | ✅ `LinSourceVerifier.verify()`：真正 `loadScript`+`init`，返回 `sources` 非空才允许落库；不看代码字样（社区脚本普遍混淆，正则必误判） |
| 仅 HTTPS 出站 | ⚠️ **已修订为「审计不拦截」**：真机实测 kg/kw 的搜索接口本身是 http（`search.kuwo.cn`、`songsearch.kugou.com`），强制 HTTPS 会直接打死这两个平台的搜索（实测一次冷启拦截 36 次）。现改为记录明文 http 域名，安全边界靠「禁内网/回环」 |
| 禁 127.0.0.1 与内网段 | ✅ 同上；覆盖 127/10/192.168/172.16-31/169.254/localhost/.local/::1（含云元数据 169.254.169.254） |
| 单次调用超时 | ✅ 已有：`_call` 30s、探活 10s、取链预算 8s |
| 调用频率上限 + 熔断 | ✅ `LinRuntime._allowScriptCall()`：单脚本 120 次/分钟，超限冷却 20s 并直接返回失败（不进 JS） |
| 内存上限 | ⚠️ **未实现**：Dart 侧无法对 WebView JS 堆设硬上限。缓解手段是体积上限 4MB + 频率限制；若后续需硬限，应改为独立 WebView worker + 超时销毁 |
| 审计日志 | ✅ `LinSourceAudit`：导入/链接导入/更新/删除/启停/拒绝 全记录，SharedPreferences 环形保留 200 条，**只记元数据不记歌曲与个人信息**（铁律 3） |
| **更新确认（T-055）** | ✅ `LinSourceRegistry` 记录来源地址/hash/version/体积；`LinSourceUpdateService` 重新下载→结构校验→**运行时验证**→差异摘要弹窗→用户点「更新」才落盘→更新注册表+审计。**禁止静默更新**。文件导入无来源地址时明确提示「无法检查更新」 |
| 启停持久化 | ✅ `luolin_source_disabled`（已有）+ 启停写审计 |
### 22.4 兼容层版本与脚本校验（已按上游更正）
> 更正：本项目早期文档中的 `apiVersion` 字段**上游不存在**，属误记，已删除。

上游真实规则（`main/userApi/utils.ts`）：
| 规则 | 出处 |
|---|---|
| 脚本必须以 `/* ... */` 块注释开头，否则抛「无效的自定义源文件」 | `:82` |
| 头部声明 `@name / @description / @author / @homepage / @version` | `:61-80` |
| 长度上限 name24 / description36 / author56 / homepage1024 / version36（超长截断加 `...`） | `:53-59` |
| 脚本落库前 `zlib.deflate` 压缩 | `:90` |
| 宿主能力版本由 `lx.version='2.0.0'` 提供，脚本自行判断 | `preload.js:325` |

适配层实现：`runtime/loader.mjs` 的 `validateScript()` 与 `parseScriptInfo()` 已对齐上述规则。

### 22.5 自定义源的真实能力边界（已核实，与初版假设不同）
读 `lx-music-desktop/src/main/modules/userApi/renderer/preload.js` 后确认，落雪自定义源合约是：
```js
lx.on('request', async ({ source, action, info }) => {
  // action ∈ { musicUrl, lyric, pic }   ← 注意：没有 search
  // source ∈ { kw, kg, tx, wy, mg, local }(另有 xm)
})
```
| 事实 | 影响 |
|---|---|
| `action` 只有 `musicUrl / lyric / pic`（后两者仅 `local`） | **自定义源不能搜索**，只能对已知歌曲取链 |
| 返回 `musicUrl` 必须是 http(s) 且 ≤2048 字符 | 校验规则可直接照搬 |
| 质量档 `128k / 320k / flac / flac24bit` | 音质映射以此为准 |
| 脚本跑在独立 renderer + contextIsolation | 对应我们的"独立 realm + 事件桥" |

**因此音源池分两层**：
| 层 | 成员 | 能力 |
|---|---|---|
| 搜索源 | kg/kw/tx/wy/mg/bd | search + getUrl + lyric |
| 取链源 | 内置各平台 + 用户导入脚本 | getUrl(+lyric/pic)，**不参与搜索** |
导入源定位为"**同平台的额外取链者**"：与内置脚本**并列**参与该 platform 取链，谁先成功用谁。候选池条目 = (Recording, source, urlProvider)。

#### 22.5.1 分层实现状态（2026-12-03 核查）
| 结论 | 证据 |
|---|---|
| **搜索不经过脚本**：搜索只调 musicSdk bundle（`runtime.html` 的 `__linSearch` → `window.__linMusicSdk.search`），从不遍历 `_caps` | `assets/lin/runtime.html:419` |
| **取链只取声明了 `musicUrl` 的源**：`candidatesFor()` 按 `actions contains 'musicUrl'` 过滤 | `services/lin/luolin_source_service.dart:256` |
| 导入源天然不参与搜索（它只能被 `dispatch(musicUrl)` 调用） | 同上两条共同保证 |
| 分层语义已用单测锁死，防回归 | `test/services/lin_source_layering_test.dart`（6 条：仅 musicUrl 入候选/无 musicUrl 不入/未启用不入/hasSourceFor 口径一致/音质兜底/平台隔离） |
| `(Recording, source, urlProvider)` 中的 urlProvider：**仍在取链时确定**，记录在 `LinResolveResult.scriptId` 与取链诊断气泡；未回写到候选池条目 | 现状约束，见下方说明 |

> urlProvider 未落候选池的原因：候选池条目在**搜索阶段**入池，此时尚未取链、无法知道最终由哪个脚本供链；
> 若强行回写会破坏「同 sourceTag 去重」与不可变快照语义。当前由取链诊断（`lin_resolve_tracer`）承担
> 「这一条实际是谁取的」的可解释性，满足排障需要。若后续要做「按脚本统计命中率」，应以取链结果为数据源，而不是候选池。

### 22.6 内置源没有取链能力（已核实，影响架构）
| 事实 | 证据 |
|---|---|
| 内置源 getMusicUrl 走 `apis(source)` | `musicSdk/kg/index.js:19` |
| `apis()` 依赖 `apiSourceInfo`，该数组为空 | `musicSdk/api-source.js`；`api-source-info.ts`（全部注释） |
| 各源 api-test 取链指向已死服务 `ts.tempmusics.tk` | `kg/tx/wy/mg/bd/api-test.js:8` |
| 库存状态 `assertApiSupport` 恒 false | `store/utils.ts:14`；`Search/MusicList/useList.ts:41` |

**结论**：内置源 = **搜索源**；取链只能来自 **导入源（user_api）** 或我们自研。
→ 候选池的 `urlProvider` 取值两类：`builtin-kugou`（酷狗概念版官方接口，仅 kg）与 `user:<id>`（洛林脚本）。两者**并列**，无主次。

### 22.6 兼容层必须提供的脚本 surface
| surface | 说明 |
|---|---|
| 事件 | `on('request')` 注册；`request / inited / updateAlert` 三个事件名 |
| `lx.request` | HTTP 出站（含代理），走宿主代理 → 可审计/限速 |
| `lx.utils.crypto` | `createCipheriv / publicEncrypt / randomBytes / createHash`（AES/RSA/hash） |
| `lx.utils.buffer` | `inflate / deflate` 等（zlib） |
| 校验 | `musicUrl` 长度 ≤2048 且 http(s)；`lyric` ≤51200，`tlyric/rlyric` ≤5120，`lxlyric` ≤8192 |

### 22.6.1 脚本请求的实际入参（已核实）
```js
// 出处：src/renderer/core/useApp/useInitUserApi.ts:52-55
{ source, action: 'musicUrl', info: { type, musicInfo: songInfo } }
```
- `songInfo` 为旧版结构（`common/utils/tools.ts:58 toOldMusicInfo`）：name/singer/source/songmid/interval/albumName/albumId/types/_types；kg 追加 `hash`/`albumAudioId`；tx 追加 `strMediaMid`/`albumMid`/`songId`；mg 追加 `copyrightId` 等。
- `_types[quality] = { size, hash }`（**逐音质 hash**）。
- 返回值：脚本返回 URL 字符串；runtime 校验后包装为 `{ source, action, data: { type, url } }`。
> 踩坑记录：早期实现误将 songInfo 直接作为 `info`，导致社区源报 `reading 'hash' of undefined`。已修正。

## 22.7 出厂内置源（默认音源池）
### 22.7.1 定位
出厂即内置若干**社区常用、相对稳定**的落雪音源脚本，作为默认取链能力；用户仍可通过链接自行导入更多。
注意：内置的是**取链脚本**（提供 musicUrl），不是"能搜索的内置源"（内置搜索源见 §22.6）。

### 22.7.2 内置形态（已定稿：在线链接 + 首次拉取缓存）
**内置 = 一份"源地址清单"（若干 URL）；首次使用时拉取脚本 → 落地缓存 → 之后离线可用。**

上游语义参照（已核实）：`UserApiOnlineImportModal.vue`
- `:64` `httpFetch(url, { follow_max: 3 })` 拉脚本文本
- `:72` 脚本大小上限 **9MB**
- `:79` → `importUserApi(script)` → `main/userApi/index.ts:9` `importApi(script: string)`

| 项 | 规则 |
|---|---|
| 内置内容 | **只放 URL**（不放脚本本体）→ 规避再分发授权问题 |
| 首次使用 | 用户一次确认（可"全部添加"）→ 拉取并缓存 |
| 离线 | 缓存后不依赖网络 |
| 更新 | 重新拉取；配 `updateUrl` 与 updateAlert（需用户确认） |
| 失败 | 拉取失败给明确提示；该源标记不可用，不影响其他源 |
| 兜底 | 内置 2~3 个候选源；允许用户自行修改/追加 URL |

### 22.7.3 数据结构
```jsonc
{
  "id": "builtin:<name>",
  "name": "示例源",
  "author": "", "version": "1.0.0", "apiVersion": 1,
  "trust": "bundled",                 // bundled | imported | marketplace
  "platforms": ["kw","kg","tx","wy","mg"],
  "scriptSnapshotPath": "...",        // 形态 a/c
  "updateUrl": "https://...",         // 形态 b/c，可空
  "enabled": true, "weight": 100
}
```

### 22.7.4 启动与更新
1. 启动从本地快照加载（离线可用）。
2. 每 7 天（可配）静默检查 `updateUrl`；有新版**提示用户确认**后更新（R18#8）。
3. 加载失败/校验不通过 → 该源标记不可用，不影响其他源与 App 启动。

### 22.7.5 健康度与"内置≠可靠"
内置源同样进入 `provider_id × platform` 二维健康度、熔断与探测预算体系。
社区源随时可能失效；**内置只解决"开箱有源"，长期可靠性来自治理层**。

**巡检闭环（2026-11-17，T-081）**：
- 音源管理页打开时 + 每 24h 后台（受电池优化约束），对已启用源做一次样本歌曲探活（`_probe`），更新 health 的 lastOkAt/lastFailAt。
- 连续失败 → 熔断（已有）；**过期未验证**（lastOkAt 超过阈值）→ 标"待验证"而非直接判死。
- **失效不删数据**：探活失败只标注 + 提示"重新导入/替换"，绝不自动删除源配置或用户歌单（R-5）。
- 引导：全源可用性面板（F-015）展示失效源 + 一键跳音源页导入。

### 22.7.6 实测筛选与出厂源清单（2026-11-17，T-087）

> 首版内置社区源 huibq 上游 503 → 洛林歌曲全部播不了。改为**实测筛选**，不看"链接是否活着"。

**筛选方法（五步，缺一不可）**：
1. GitHub API 找维护活跃的源仓库（如 `pdone/lx-music-source`，11.3k star）。
2. 逐个下载，校验合约（`@name` 头 + `lx.on('request')` + `musicUrl`）。
3. **沙箱真实取链**：复用 `testing/lx-adapter` 沙箱，用真实歌曲（晴天/周杰伦 kg hash）dispatch。
4. **内容级校验**：Range 请求看 200/206 + `content-type` + 音频魔数（ID3/fLaC/MP3 帧）。
5. **换歌比对（防假源关键步）**：同一源取不同歌曲，若 URL 完全相同 → **假源**。

**出厂内置（3 个，实测通过）**：
| 源 | 特点 |
|---|---|
| 星澜聚合 xinglan | 多后端冗余（QQ/酷狗/网易），最稳 |
| 星海 xinghai | 实测可用 |
| HelloWorld helloworld | 实测可用 |

**已排除**：huibq（503）、星海旧实例、oaipai（404）、api.huibq.com / api.lingchuan.com（DNS 失败）、
**qingliang（假源：晴天/稻香/tx 返回同一 gitcode 图床 URL → 会播错歌，违 R-2）**、
changqing/qdy、ikun/juhe/feichangdao/hyw、suyin/huanyin（不支持 kg）。

> **假源识别必须作为常驻检查**：返回固定 URL 的"源"会让用户听到错误的歌，
> 属红线 R-2（静默替换版本）的同类危害。T-087 实测记录见
> `testing/test-reports/20261117-community-sources-live.md`。

## 23. 双源并列搜索（方案 A）与会话预算
> 语义变更（2026-11-16，决策 R35）：搜索不再是"酷狗为主 + 洛林渐进补足"，
> 而是**两源并列混排**。同一首歌两源都有 → **显示两条**，各标来源。

### 23.1 查询策略（并列，不分级）
| 源 | 查询时机 | 说明 |
|---|---|---|
| 酷狗 | 每次搜索 | 概念版官方接口，走账号态 |
| 洛林源池 top N（按 weight × 健康度） | 每次搜索（**并发**） | N 默认 2，用户可在音源管理页调整 |
| 其余已启用洛林源 | 用户下滑 / 点"更多" | 渐进追加，不阻塞首屏 |

关键：**两源并发发起，不是等酷狗失败才发**。任何一源失败都只影响它自己那一批结果。

### 23.2 合并与排序（并列展示核心规则）
- **不去重**：不同 `source` 的条目一律保留为独立行。
- **不合并**：同一 Recording 在 kg 与 kw 各有副本时，两行都展示（这是 Feature，不是 Bug）。
- 排序：先按**查询相关度/置信度**降序，同分时按 `源权重 × 健康度`；**不做"酷狗优先"**。
- 每行必须携带 `sourceLabel`（"酷狗" / "洛林·酷狗" / "洛林·酷我" ...），UI 直接渲染，禁止二次推断。
- 置信度 < 60 的条目仍展示，但标"疑似"，排在后面。

### 23.3 渲染与预算
- 两源结果**谁先回谁先渲染**，另一源结果到达后插入到对应排序位（列表做稳定动画，不整页跳动）。
- 单源搜索预算 **6s**（2026-11-16 实测校准）。超时即放弃该源；
  **放弃只影响该源**，另一源结果照常展示。

  > 数值来源（真机实测，非估算）：初版设 1.5s → Android WebView 冷启动
  > （载入 runtime.html + 304KB musicSdk bundle + 依赖打桩）本身就要 ~1.5s，
  > 导致**首次搜索必定超时**。真机日志：`kg 超时 / kw 超时 / tx 超时 / mg 超时`，
  > 耗时全部卡在 1611~1801ms。放宽到 6s 后实测 284~889ms 全部成功。
  >
  > 预算放宽**不影响首屏体验**：洛林搜索是 `unawaited()` 并发 + 晚到追加，
  > 不阻塞酷狗结果渲染（见 §23.1）。
- 全部请求并入**设备级全局令牌桶**；多设备同账号加 0~800ms 随机抖动错峰。

### 23.4 取链条目级扇出（用户点某一条之后）
- 用户点哪一条，就只用**那一条所属源**取链，**不跨源借用**。
- 该源内部可按 §22 多脚本并发（同一 source 的多个 urlProvider，先成功者用，并发上限 3）。
- 该源取链失败 → **只标该条失败**（灰化 + 原因码），不自动去另一源替它播（那是替换语义，已废止）。
- 用户可自行点另一源那条播放。

## 24. 时钟偏差与直链有效期
- 直链 `expireAt` 依赖本地时钟，设备时间不准会误判过期/未过期。
- 处理：以服务端响应 `Date` 头校正本地偏移（记录 `clockSkew`），过期判断使用校正后时间。
- 提前 **30~60s** 静默刷新即将过期的直链，避免播到一半断（剧本 A 的根因之一）。

#### 24.1 实现状态（2026-12-03，T-047）
| 规则 | 实现 |
|---|---|
| `clockSkew` 校正 | ✅ `ClockSkewService`：从 `_bridgeHttp` 的响应 `Date` 头校正；净偏差 ≥30s 才打日志；**偏差 >24h 拒采**（防错误响应头毒化时钟） |
| 过期判断用校正时间 | ✅ `LinGovernanceDb.getCachedUrl` 改用 `ClockSkewService.now()` |
| 提前 30~60s 静默刷新 | ✅ `urlRenewAhead = 60s`：距过期不足 60s 即视为过期，触发重新取链（避免播到一半断流） |
| HTTP-date 兼容 | ✅ RFC 1123 + RFC 850/asctime 兜底解析 |

#### 25.2 歌曲级体检实现状态（2026-12-03，T-025 / PRD F-016）
| 规则 | 实现 |
|---|---|
| 入口在歌单页顶部 | ✅ 歌单页 AppBar「洛林成员体检」图标（**仅当歌单含洛林成员**时出现） |
| 只扫洛林成员 | ✅ `LinPlaylistHealthScanner.eligible`：需 `sourceTag` + `linMusicInfo`（酷狗条目不在范围内） |
| 限速与预算 | ✅ 单轮上限 100 首、每首间隔 250ms、可取消 |
| 不阻塞 UI | ✅ 进度对话框 + 逐条回调；`shouldStop` 支持中断 |
| 汇总 C/D 级清单 | ✅ 结果面板列不可播条目 + 原因标签（复用 `UnplayableReason`） |
| 一键重新绑定/批量查找/忽略 | ⏳ **未实现**：当前只报告不动作。这是刻意的——R-4/R-5 要求不代替用户做搜索决定，自动批量替换必须用户显式确认，留作后续独立设计 |

#### 25.1 实现状态（2026-12-03，T-048）
| 规则 | 实现 |
|---|---|
| 恢复时逐条重验 | ✅ `_verifyRestoredQueue()`：启动 3s 后后台跑，单次上限 30 条 / 12s 预算 |
| 本地文件 > 在线源，按原属源 | ✅ `RestoredQueueVerifier`：优先级 localFile(0) > linOnline(1) > kugouOnline(2) > other(3)；洛林条目从 `sourceTag` 解析原平台，**不跨源**（R-2） |
| 不阻塞 UI | ✅ 先 `notifyListeners()` 显示队列，再 `unawaited` 后台补齐 |
| 不产生云端写入 | ✅ 全程只读 + 本地灰化标记 |
| 失败只灰化不删 | ✅ 走 `_markLinFailed`（R-5） |

## 25. 队列恢复与重验
- 混合队列持久化后恢复时，**逐条重验**：本地文件 > 在线源（按条目原属源取链，不跨源）。
- 恢复时不阻塞 UI：先显示队列与灰化状态，后台按 P0/P1 预算补齐。
- 恢复过程中不产生云端写入（队列不是云对象）。

---

## 26. 命名消歧：两个"酷狗"
| 名称 | 含义 | 接口 | 账号 |
|---|---|---|---|
| **酷狗源** | 概念版官方客户端接口 | 概念版 API（md3 `kugou_api_client`） | 需要，含会员权益 |
| **洛林·酷狗**（洛林源 · 酷狗） | 洛林池中由落雪实现的 `kg` 源 | 落雪 kg 实现 | 无需账号 |
规则：UI、文案、日志、文档全面区分；音源管理页中内置源一律前缀"洛林·"（洛林·酷狗 / 洛林·酷我 / 洛林·QQ / 洛林·网易 / 洛林·咪咕 / 洛林·百度）。

## 27. 取链源选择与二维健康度
### 27.1 选择策略
```
候选取链顺序：内置该平台实现（洛林·X）→ 用户导入源（按 (源,平台) 健康度降序）
并发上限 3；800ms 内先成功者用；其余取消（cancelHttp）
```
### 27.2 健康度维度
`source_health` 主键改为 **(provider_id, platform)** 复合：
```sql
source_health(provider_id TEXT, platform TEXT, window_start INT, ok INT, fail INT,
              p95_ms INT, fail_403 INT, fail_404 INT, fail_sign INT, fail_risk INT,
              consecutive_fail INT, circuit_state TEXT, PRIMARY KEY(provider_id, platform, window_start))
```
理由：一个导入脚本可能只适配 `tx`，对 `kg` 恒失败；按源一维统计会把它整体误判为坏源。

## 28. 导入源的适用范围与生命周期
### 28.1 适用范围（必须在 UI 展示）
导入源声明支持哪些平台 → 源于 `action.musicUrl` 的 `source` 取值集合。音源管理页展示："可为 酷我 / 酷狗 / QQ / 网易 / 咪咕 取链"。
### 28.2 生命周期
| 阶段 | 规则 |
|---|---|
| 导入 | 校验结构 + 必填 `apiVersion` + 记录 hash/大小/来源 URL |
| 存储 | **脚本落本地**，启动从本地加载（离线可用）；`updateUrl` 仅用于检查更新 |
| 更新 | **必须用户确认**：展示 hash、apiVersion、大小变化 diff 摘要；禁止静默更新 |
| 停用 | 保留配置、脚本、健康度；不参与取链 |
| 删除 | 清理脚本与健康度；已下载媒体不受影响 |
| 审计 | 导入/更新/停用/删除写 `audit_log` |

## 29. 搜索交互细节
- **显式"搜索全部源"入口**：L2/L3 自动升级之外，用户可主动触发全源搜索（每会话限 1 次）。
- **去重**：源内按 `id` 去重；**跨源不合并**（同名不同版本是不同实体）。
- **可播性着色成本控制**：只预探测**首屏可见前 10~20 条**；滚动进入视口再按 P2 补探。
- **输入**：搜索框输入防抖 300ms；搜索历史本地保存（设备级）。
- **体检分离**：音源体检（每源一次测试请求）与歌曲体检（逐首）为两个独立入口。

### 29.1 实现状态（2026-12-03，T-056）
| 规则 | 实现 |
|---|---|
| 显式「搜索全部源」入口 | ✅ 搜索页顶端 ⚡ 按钮，**仅当上次有平台失败时出现**；每会话限 1 次（`FullSearchQuota`）。语义定为「重试失败的平台并合并结果」——搜索链路本就不走脚本冷却，硬造「绕过限速」是假动作 |
| 去重 | ✅ `SearchInteractionPolicy.dedupeWithinSource`：源内按 `sourceTag\|id` 去重；**跨源不合并**（R35，同 id 不同源各显示一条） |
| 着色成本控制 | ✅ 只探首屏前 `prescreenBudget=15` 条，总预算 6s；不可播的在副标题标原因。**不写源健康度**（搜索阶段失败不代表源故障） |
| 输入防抖 | ✅ `debounce = 300ms`（原 250ms，对齐本节） |
| 搜索历史本地保存 | ✅ 已有（`search_history`，设备级） |
| 体检分离 | ✅ 音源体检（洛林音源页探活按钮）与歌曲体检（T-025）为两个独立入口 |
---

## 30. 分发通道与测试版遥测
### 30.1 版本号与 versionCode
| 项 | 规则 |
|---|---|
| 语义化 | `MAJOR.MINOR.PATCH`；beta 加 `-beta.N` |
| 测试线 | **领先正式线 1~2 个**（正式 v0.1.0 → 测试 v0.2.0-beta.1） |
| Android versionCode | 必须**全局单调递增**；beta 在基线上预留偏移（如 `base + 50`），保证：① beta 可覆盖安装正式 ② 正式追上后能覆盖 beta |
| Windows | electron-builder + semver；beta 与 stable 分目录分发 |
| 回退 | **禁止跨轨回退**：正式版 schema 版本低于设备上的 schema → 拒绝启动并提示"请升级或清数据" |

### 30.2 schema 降级保护（关键）
```
启动时：db.schemaVersion vs app.supportedSchemaMax
  schemaVersion > supportedSchemaMax  → 拒绝启动，提示"检测到更高版本数据，请升级应用或导出备份后清空"
  schemaVersion < supportedSchemaMin  → 执行迁移链
```
理由：beta 可能升级 schema；若用户回退正式版而直接读写，会静默损坏数据。

### 30.3 遥测（仅 beta）
| 上传 | 不上传 |
|---|---|
| 崩溃堆栈、异常类型、发生位置 | 账号 / token / cookie |
| 应用版本、轨道、schema 版本 | 歌单名与内容、搜索词 |
| 设备型号、系统版本、ABI | 下载文件名与路径 |
| 源健康度聚合（源 id + 成功/失败计数） | 导入源脚本内容 |
| 脱敏后的最近 N 条诊断日志 | IP（服务端不落库） |

规则：
1. **仅在 beta 通道启用**；正式版代码路径中不存在上传播口。
2. 上传前**本地脱敏**（复用铁律 3 的脱敏规则）+ 大小上限（如 512KB/次）。

## 31. 播放页风格系统（v0.4.0 / PRD F-022，2026-11-17）

**枚举 + 工厂（非布尔）**：`PlayerStyle { md3, am, lin }`，ThemeProvider 加 `playerStyle` getter/setter，
持久化键 `player_style`（string，兼容旧 `use_am_style_player` bool 单向迁移）。
`useAmStylePlayer` 保留为派生 getter（`playerStyle == am`），避免改动宿主 100+ 处引用。

**切换不中断（F-022 硬约束）**：所有风格共用同一 player_provider；切换只换视图层，不动播放状态。
路由工厂按 playerStyle 选 FullPlayer / FullPlayerAm / StyleLin。

**本轮 StyleLin 策略（YG 拍板方式二）**：先复用现有 MD3 布局占位（StyleLin 路由指向 FullPlayer，
保证三风格可切换且不中断播放）；视觉与动效（唱片旋转/切碟/逐字歌词布局）下一轮精修。

## 32. 歌词行选中播放（v0.4.0 / PRD F-025）

两级确认：单击歌词行→选中（行尾出现播放按钮，**不立即跳转**）→点按钮才 seek。
- 选中期间暂停自动跟随、豁免 5s 自动回弹；点播放后恢复跟随。
- 逐字取该行首字 startTime，逐行取行首；取消选中：点空白/滚走/超时3~5s。
- seek 失败回退重起播到该位置；无障碍读出"第N行，时间2:15，从此处播放"。
- 复用 apple_lyrics_view.dart 的 onSeek 基础，把"点即跳"升级为两级确认。
3. 端点公开后必须：**限流**（每设备/每小时）+ **签名**（HMAC(appSecret, payload)）+ 服务端校验，防刷。
4. 用户可查看"将上传什么"（关于页 → 遥测说明 → 预览本次载荷）。
5. 失败静默（不影响使用），本地保留待下次尝试。

### 30.5 单向升级与发布纪律
- **不支持设备内降级**：正式线/测试线各自向前；降级只能卸载重装旧包。
- 因此：
  - 只实现 **upgrade 迁移链**，不实现 downgrade（省成本）。
  - **schema 高版本保护必须保留**——卸载重装、系统备份恢复、Windows 卸载保留 `%APPDATA%` 等路径仍会让旧版读到高版本数据。
  - versionCode 纯单调递增，无需为降级预留偏移。
  - 两渠道**共用同一 applicationId**（否则数据不互通、变成两个 App）。
- **发布纪律**：同一 `MAJOR.MINOR.PATCH(-beta.N)` 不得重复发布；任何构建变更必须递增版本号，否则用户无法覆盖安装、也无法区分。
- 通道开启提示必须写明摩擦成本："在正式版追上之前无法直接切回，回退需卸载重装"。

### 30.4 通道切换
- 测试版 → 正式版：提示"数据结构可能不兼容"，要求先导出备份。
- 正式版 → 测试版：允许，正常迁移。
- 两个通道共享同一 bundle id / appId（否则不能互相覆盖）。

## 31. 音频层兼容（承接解码能力过滤）
### 31.1 候选硬过滤
```
可用候选 = 候选集合
  ∩ { c | c.format ∈ deviceDecoderCapabilities }        // 硬过滤
  ∩ { c | c.quality ≤ 用户音质上限 }                      // 软偏好
  ∩ { c | (member_uid, c.provider_id) ∉ source_blocklist } // 歌曲×源黑名单
按置信度 + 健康度排序
```
- 设备能力来源：复用 md3 的 `audio_decoder_capabilities.dart`（26KB，已实现探测）。
- 过滤掉的候选不参与健康度统计（避免"设备不支持"被记成"源故障"）。

#### 31.1.1 实现状态（2026-12-03，T-057 + T-062）
| 规则 | 实现 |
|---|---|
| 格式硬过滤（设备解码能力） | ✅ `LinFormatGuard`：取链时按 `audio_decoder_capabilities` 快照**降级**音质（flac24bit→flac→320k），避免取到本机解不了的格式。**fail-open**：快照缺失/格式未知/位深 unknown 一律放行（三态不塌陷） |
| 歌曲×源黑名单 | ✅ `LinSourceBlocklist`：按 (songId, scriptId) 记失败，连续 3 次进入 7 天屏蔽；成功一次即清除；`resolve(songId:)` 过滤黑名单候选 |
| 过滤掉的候选不计健康度 | ✅ 设备明确不支持时直接跳过并 `failLog`，**不调 recordFail**；新增 `LinFailKind.deviceUnsupported` |
| 快照来源 | ⚠️ 读本地缓存快照（启动预热）。首次安装未探测过时为空 → 全部 fail-open；用户打开「音频解码能力」页触发一次探测后长期有效 |
| 用户音质上限（软偏好） | ⏳ 未实现（依赖设置项，属 F-013 音质设置范围） |

### 31.2 流类型
- 取链时标记 `streamKind: file | hls`（由 Content-Type / URL 后缀判定）。
- `hls`：禁用下载；seek 走"仅关键帧"策略；投屏前先转封装（后续）。

#### 31.2.1 实现状态（2026-12-03，T-057 剩余）
| 项 | 实现 |
|---|---|
| `streamKind: file\|hls` 标记 | ✅ `LinStreamKindDetector`：Content-Type 优先（mpegurl / dash+xml），其次 URL 路径后缀（.m3u8/.m3u/.mpd，**先剥 query**）；未知 fail-open 按 file。结果写入 `LinResolveResult.streamKind` 并记入诊断 |
| hls 禁用下载 | ✅ 能力已提供（`LinStreamKindDetector.isDownloadable`）。**当前 App 内没有洛林歌曲的下载入口**，故天然满足；守卫保留给未来新增下载功能 |
| seek 仅关键帧 | ⚠️ 未写代码：HLS seek 由 Media3/ExoPlayer 内部按分片处理——**这是播放器行为，不是我们能设的参数**。已在诊断面板标注「seek 按分片」，避免 UI 承诺精确 seek |
| 投屏前转封装 | ⏳ 后续（无投屏功能，YAGNI） |

#### 31.3.1 焦点策略核查结论（2026-12-03，T-057 剩余）
**结论：§31.3「外部打断恢复默认继续原源」当前结构上已满足**，无需新增代码。

证据（`player_provider.dart` 全量检索）：
- 无 `audio_session` / `interruption` / `focusLoss` 相关监听（Dart 侧 0 处）；
- 无原生 `onAudioFocusChange` 处理（Kotlin 侧 0 处）；
- 焦点由 just_audio + Media3 内部托管：失焦暂停、得焦恢复，**不经过任何取链路径**；
- `_resolveAndPlayCurrentSong()` 的 12 个调用点均为：启动恢复、切歌、重试、异常续播——**没有一个是焦点恢复**。

> 因此「听一半跳到另一个源」在当前实现中不可能发生。若将来新增焦点回调，必须复用当前 URL（不得重解析），否则会破坏本节约束。

### 31.3 音频焦点
- 外部打断恢复：默认**继续原源**，避免"听一半跳到另一个源"。

## 32. 并发与一致性
| 场景 | 方案 |
|---|---|
| SQLite 多写入方（播放器/UI/后台/MCP） | **单写者**：所有写经一个写队列；读走 WAL；写事务短小 |
| MCP/DSL 并发改同一歌单 | 歌单级 `revision` CAS：读带版本、写校验，冲突返回最新态让调用方重试 |
| 并发导入 | `import_job` **串行队列**，一次一个，其余显示"排队中" |
| 探测与用户操作竞争 | 用户操作（P0）可**抢占/取消**在途探测（依赖 `cancelHttp`） |

## 33. 开发者调试面板（隐藏入口）
连点版本号 7 次开启，含：
强制某源失败/返回空/返回错误码；模拟 20028 风控；清空或重置健康度/候选池/L3/负反馈；查看当前歌曲候选池与评分明细；触发/解除熔断；切换账号态（游客/账号A/账号B）；导出诊断包（复用 md3 `diagnostic_exporter`）；清数据三档（缓存/歌单/全清）。

---

#### 33.1 实现状态（2026-12-03，T-059）
| 能力 | 实现 |
|---|---|
| 隐藏入口 | ✅ 洛林音源页「音源治理」行**长按**进入（无可见入口，避免普通用户误触） |
| 治理现状 | ✅ 候选池/黑名单/云队列/导入注册/自有存储体积/时钟偏差/当前账号 |
| 重置类（可逆、不碰歌单） | ✅ 重置健康度（`resetHealth` 只清健康度不动脚本）、清候选池、清黑名单、清云队列、重置时钟、立即清扫 |
| 故障注入 | ✅ `LinDebugOverrides`：按脚本注入 net/gone/srv/rate/auth/right/empty，接入 `resolve` 每源分支。**默认关闭**，关闭时规则不生效且清空 |
| 导出诊断包 / 三档清数据 | ⏳ 未实现（复用 md3 `diagnostic_exporter` 与清数据入口，属后续） |
| 切换账号态（游客/A/B） | ⏳ 未实现（需真实账号切换，风险高，留后续） |

### 33.2 applicationId 变更决策（2026-12-03，T-064）
**结论**：只改 `applicationId`，不动 `namespace`。

| 项 | 是否改动 | 原因 |
|---|---|---|
| `applicationId` | ✅ 改 | 用户/系统可见的正式标识；发布后不可改，故尽早 |
| `namespace` | ❌ 不改 | 编译期包名，与标识无关；改动需搬 Kotlin 目录树，高风险零收益 |
| Kotlin `package`/`import` | ❌ 不改 | 跟随 namespace |
| MethodChannel 名（`com.md3music.md3music/xxx`） | ❌ 不改 | 纯双端字符串键，与 appId 无关；Dart+Kotlin 共 170+ 处 |
| 自用广播 ACTION（`com.md3music.md3music.ACTION_*`） | ❌ 不改 | 发送/接收两端一致即可 |
| `authorities` / `FileProvider` | ✅ 自动跟随 | manifest 用 `${applicationId}` 占位，无需手改 |

> 副作用：applicationId 变更 = **新应用**，旧包数据不迁移（符合 R20 单向升级语义，不做降级/迁移）。

## 34. 平台范围与远期目标（不做死）
### 34.1 范围
| 平台/形态 | 首版 | 说明 |
|---|---|---|
| Android 手机 | ✅ | 主战场 |
| Windows 桌面 | ✅ | 主战场 |
| Android TV | ⏳ 远期 | md3 已有 `MD3_TV` 编译开关 + dpad 焦点引擎，保留可用 |
| 平板 / 折叠屏 / 横屏 | ⏳ 远期 | md3 已有 `responsive_layout`；新播放页不得写死手机尺寸 |
| 车机模式 | ⏳ 远期 | md3 已有 `car_mode`（21 文件） |

### 34.2 架构留口（现在不做，但别做死）
1. **播放页风格注册表**预留"输入模式变体"维度：`resolve(style, inputMode: touch | dpad)`，首版只实现 `touch`。
2. 布局使用响应式断点（宽度驱动），不写死 360dp 假设。
3. 交互事件走语义化动作（`next / prev / playPause / seek`），不直接绑触摸手势，便于未来接 dpad/遥控器。
4. 不提前实现 TV/车机逻辑（YAGNI），只保证接口不与手机形态耦合。

## 35. 标识与打包
| 项 | 值 |
|---|---|
| Android `applicationId` | `com.luolinmusic` |
| Android 显示名 | 洛林音乐 |
| Windows `appId` | `com.luolinmusic.desktop` |
| Windows productName | 洛林音乐 / LuolinMusic |
| 渠道 | beta 与 stable **共用同一 id**；与酷狗概念版**不同 id**（可共存） |
| 图标 | 暂用默认资源，后续替换（替换不改 id，不影响升级） |
- 注意：`applicationId` **发布后不可再改**（改了等于新 App，用户数据与升级路径全断）。

## 36. 桌面歌词 / 小组件 / 输出设备的边界
| 能力 | 首版策略 |
|---|---|
| 桌面歌词 | 仅逐行（LRC）；逐字后续再评估 |
| 桌面/主屏小组件 | 只显示"当前播放的歌"（不区分来源）；不显示洛林标签 |
| 快捷操作（长按图标） | 沿用宿主现有项，不新增源相关项 |
| 输出设备切换（蓝牙/USB DAC 插拔） | 继续原源，不重新取链（与音频焦点策略一致） |

---

## 37. Android 端接入设计（v0.1.0）
### 37.1 环境现状（已核实）
| 项 | 状态 |
|---|---|
| Android SDK | ✅ 实际使用 **`<ANDROID_HOME>`**（junction 到原路径） |
| adb 设备 | ✅ **真机已连接**（`adb devices` → 1 台 device 状态） |
| Java | ✅ 21 |
| Flutter/Dart | ✅ `flutter 3.50.0`（Dart 3.14）装于 `<FLUTTER_HOME>` |
| Gradle | ✅ 9.5.0（腾讯镜像；注意只改 `distributionUrl=` 行，被注释的同名行不用动） |
| AGP | ✅ 9.3.1 |
| NDK | ✅ 28.2.13676358（`sdkmanager` 装，2173MB） |
| JAVA_HOME | ✅ `C:\Program Files\Java\latest\jdk-21`（指向 jdk-21 子目录，不是 latest 根） |
| 镜像变量 | ✅ `FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn`、`PUB_HOSTED_URL=https://pub.flutter-io.cn` |
| 构建命令 | `flutter build apk --debug --flavor lite`（lite 免 `mss-model.tflite`） |

**SDK 路径说明（必需，否则构建必失败）**：
原路径 `<ANDROID_SDK_REAL>` **含空格**，Gradle/CMake 会解析出错。
已建目录联接：`mklink /J <ANDROID_HOME> "<ANDROID_SDK_REAL>"`，
所有构建脚本统一用 `ANDROID_HOME=<ANDROID_HOME>` / `ANDROID_SDK_ROOT=<ANDROID_HOME>`。

### 37.2 挂载点（已定位）
md3 的在线歌曲取链集中在 `KugouApiClient().getSongUrlWithFallback(...)`，**全库 15 处调用**（`player_provider.dart` 14 处 + `dlna_provider.dart` 1 处）。
`_resolvePlaybackUrlImpl` 对在线歌曲直接返回 `song.url`（不再取链），说明**取链发生在更早**。

> **方案已作废（2026-11-16，决策 R35）**：原拟的 `resolveWithLinFallback` 是
> "酷狗先试、失败才落雪"的**补足语义**，与"两源同级"直接冲突，已废弃。
> 实际上线形态如下 —— **不包装、不改 15 处调用点**，而是由条目自身携带来源。

**真实落点（2026-11-16 深核修正）**：交接记录所述「`_resolvePlaybackUrlImpl` 附近」与实际不符——
该函数对 `song.isOnline` 直接 `return song.url`（`player_provider.dart:7620`），不取链。
取链真实发生在 14 处 `KugouApiClient().getSongUrlWithFallback(...)`，其中主路径三条：

| 入口 | 行（2026-11-16） | 触发 |
|---|---|---|
| `playOnlinePlaylist` | :4529 | 搜索页点击（`search_page.dart:672`）|
| `playOnlineSong` | :4268 | 单曲播放 |
| `_resolveAndPlayCurrentSong` | :5780 | 下一首 / 队列恢复 |

另有登录门 `:4480`（`!isLoggedInWhenReady() → onLoginRequired()`）对洛林条目同样生效，
违反 F-014 纯洛林模式，必须一并按 `sourceTag` 跳过。

```dart
// 实际实现（main-code/lib/services/lin/luolin_source_service.dart）
// Song.sourceTag: null/'kugou' → 酷狗；'lin:<platform>:<platform>' → 洛林某平台
class LuolinSourceService {
  /// 洛林源**独立**取链。与酷狗 /song/url 互不兜底、互不覆盖。
  /// 某源失败只影响该源那一条，另一条照常可播（故障隔离）。
  Future<LinResolveResult> resolve(
    String platform,
    Map<String, dynamic> musicInfo,
    String quality,
  );
}
```

**取链路由（已接线，T-085 ✅ 2026-11-16）**：
```
Song.sourceTag == null 或 'kugou'  →  KugouApiClient().getSongUrlWithFallback(...)
Song.sourceTag == 'lin:kg:kg'      →  LuolinSourceService.resolve('kg', ...)
```
**红线**：不得跨源借用 —— 洛林条目不能拿酷狗的直链，反之亦然（R-3 不虚标音质的前提）。

### 37.3 运行时：隐藏 WebView 承载社区源脚本
md3 已依赖 `webview_flutter: ^4.10.0`（当前用于签到验证码），可直接复用。
```
Flutter (Dart)
  ├─ LinRuntime：管理隐藏 WebView，加载 assets/lin/runtime.html
  │    ├─ JS 侧实现 lx.*（on/send/request/utils.crypto 等）
  │    ├─ 注入社区源脚本（本地缓存）
  │    └─ lx.request → JavaScriptChannel → **Dart http 代发**（绕开 WebView CORS）
  └─ LinResolver：对 player_provider 暴露的取链接口
```
要点：
1. **CORS**：不能依赖 WebView 直接 fetch；一律走 Dart 桥。
2. crypto/zlib：WebView 有 WebCrypto；zlib 用纯 JS 实现（源脚本多用 inflate）。
3. 脚本缓存：与 sidecar 同语义（URL 清单 → 拉取 → 9MB 上限 → `/* */` 头部校验 → 落地）。
4. 生命周期：WebView 常驻（随播放器 service），被系统回收后重建并重放 inited。

### 37.4 分阶段（每阶段可验收）
| 阶段 | 内容 | 验收 | 状态（2026-11-16） |
|---|---|---|---|
| A1 | Flutter 安装 + `flutter pub get` + 构建 APK | 真机安装并启动 | ✅ app-lite-debug.apk 182MB |
| A2 | 隐藏 WebView 跑通：加载 fixture 源 → inited | 日志显示声明能力 | ✅ 契约 11/11 |
| A3 | 取链打通：脚本 → Dart 桥 http → 返回 URL | 拿到真实直链 | ✅ hash `B3A52A7A958BF0AED0EBFBA2E9A818B7` |
| A4 | 源治理层（并列 resolve + 独立熔断） | 每条独立取链；某源失败只影响该条 | ✅ LuolinSourceService，真机验证 |
| A5 | 健康度与熔断（Dart 版，规则对齐 sidecar） | 坏源被跳过 | ✅ 二维 key + 阈值 3 + 冷却 10min |

### 37.6 洛林搜索源（A-2 / A-3，2026-11-16 落地）

```
assets/lin/  (真机已验证)
  runtime.html        承载页：callId 双通道 + **Dart fetch 桥**（绕 CORS）
  lin-runtime.js      纯 JS lx.* + AbortSignal 垫片 + inflate
  lin-buffer.js       最小 Buffer（**跨 realm 安全判定**）
  lin-md5.js / lin-sha.js   同步哈希
  musicsdk-shim/*     Node API 打桩（crypto/zlib/dns/lyric-utils）
  musicsdk.bundle.js  落雪 musicSdk 单文件 IIFE（304KB，**源码零改动**）
```

构建：`toolchain/bundler/bundle-musicsdk.js`（esbuild alias 替换 Node 模块）。
验证：`testing/lin-android/verify-musicsdk-all.mjs`。

真机结果（Redmi M2104K10AC / Android 13 / WebView 104）：

| 平台 | 耗时 | 结果 |
|---|---|---|
| kg | 151 ms | ✅ 含 128k/320k/flac/flac24bit 四种 hash |
| kw | 486 ms | ✅ |
| tx | 733 ms | ✅（含 zzcSign SHA1） |
| mg | 618 ms | ✅ |
| wy | — | ⚠️ 上游 200 但 content-length=0（风控需 cookie），非移植缺陷 |

**并列搜索**（A-3）：4 平台并发 → 82 条合并 / 891 ms / **100% 带 sourceTag**。
预算 6s 按冷启动实测校准（初版 1.5s 导致首次搜索必超时）。

### 37.5 风险
| 风险 | 说明 |
|---|---|
| WebView 内存常驻 | Android 上约数十 MB；需在低内存设备降级 |
| 后台存活 | WebView 可能被回收 → 需重建 + 状态重放 |
| 源脚本兼容 | 依赖 `lx.version='2.0.0'`，个别脚本要求更高版本 |
| 构建复杂度 | md3 含 Rust 子服务（`libkugou_server.so`）+ `third_party/just_audio`，构建链较重 |

## 38. 自动智能切源（C方案，2026-11-18）
目标：候选池+音源池自动匹配最优候选/音源、智能切换、用户无感（YG 定调）。

- **触发**：`_resolveLinUrl` 当前源取链失败（非 silent、非限流）→ `_trySwitchCandidate`。
- **候选**：候选池同 recordingId 且同 variant（`CandidatePool.sameRecording` 硬约束，R-2）中评分≥80、sourceTag 不同的强候选，最多试 3 个。
- **主动发现**：候选池空时 `LinCandidateDiscovery.discover` 跨 kg/kw/tx/wy/mg 并发 search（总超时 6s），把同曲同版本结果补池（等价落雪 findMusic）。
- **无感切换**：成功后 `_LinPlayResult.switchedSong` 携带候选元数据，播放路径用 `baseSong.copyWith(url:)`；歌名/封面/时长不变。
- **红线**：跨平台同曲（kg版→tx版）=同实体，允许自动切；跨 variant（→Live/翻唱）绝不静默（R-2）；限流不切（防打爆）。
- **落点**：`lib/services/lin/lin_candidate_discovery.dart`（新）、`player_provider._trySwitchCandidate`。铁律10可逆。
