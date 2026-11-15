# 20261115 P1-b：社区音源实测（加载 + 取链）

> 执行：lead ｜ 方式：真实拉取 → 沙箱加载 → 真实派发 musicUrl → 校验直链可访问
> 数据来源仓：`pdone/lx-music-source`（GitHub 11,277 stars，2026-11-15 仍有更新）

## 1. 结论

| 音源 | 拉取 | 加载(i nited) | 声明能力 | 取链 | 直链可用 |
|---|---|---|---|---|---|
| **huibq** | ✅ 2.7KB | ✅ | kw/kg/tx/wy/mg | ✅ **1894ms** | ✅ **HTTP 206 / audio/mpeg / 158,253B** |
| changqing | ✅ 27.6KB | ✅ | kw/kg/tx/wy/mg | ⚠️ 返回 URL | ❌ 目标站 **HTTP 522**（源站故障） |
| lx | ✅ 64KB（混淆） | ✅ | kw/kg/tx/wy/mg/local | ❌ `block ip` | — |
| juhe | ✅ 994B | ✅ | kw/kg/tx/wy/mg | ❌ `get url failed`（其 API 500） | — |
| sixyin | ✅ 333KB | ✅ | kw/kg/tx/mg | ❌ `failed` | — |
| ikun | ✅ 5KB | ✅ | kw/wy | 未测（自身更新检查失败） | — |

**可用率 1/5**。这不是我们运行时的缺陷——5 个全部成功加载并正确声明能力，失败均发生在**源自身依赖的上游**（源站 522 / IP 封锁 / 其 API 500）。

## 2. 端到端证据（原样输出）

```
search: 晴天 / 周杰伦 hash=B3A52A7A958BF0AED0EBFBA2E9A818B7 qualitys=128k,320k,flac,flac24bit
huibq: URL=http://panspace.kuwo.cn/ec9874bee7c4a04fafe5166943f8359d/6af97185/resource/2149972737147268278.mp3 (1894ms, quality=128k)
   verify: HTTP 206 content-type=audio/mpeg content-range=bytes 0-1023/158253
```
→ **落雪搜索 → 候选 hash → 社区源取链 → 真实可播放 mp3**，全链路打通。

## 3. 二次自我纠错：`info` 的真实形状
此前我们按 `toOldMusicInfo` 直接把 songInfo 当作 `info` 传入，导致脚本报 `Cannot read properties of undefined (reading 'hash')`。
**真实契约**（`src/renderer/core/useApp/useInitUserApi.ts:52-55`）：
```js
data: { source, action: 'musicUrl', info: { type, musicInfo: songInfo } }
```
即 songInfo 被包在 `info.musicInfo` 里，`type` 与它同级。修正后 huibq 立即成功。

## 4. 对产品的三点印证
1. **运行时可用**：第三方脚本无需修改即可在我们的沙箱跑起来（5/5 加载成功）。
2. **单源不可靠**：可用率 1/5，且失败原因全在外部（源站、IP、其 API）→ **多源并行 + 健康度熔断 + 静默降级是刚需**，正是治理层的价值。
3. **内置源要放多个**：只内置 1~2 个会经常"全军覆没"；建议内置 3~5 个 + 允许用户自行追加。

## 5. 内置候选 URL 清单（已验证可加载）
| 名称 | URL |
|---|---|
| Huibq（✅ 取链可用） | `https://raw.githubusercontent.com/pdone/lx-music-source/main/huibq/latest.js` |
| ChangQing | `.../changqing/latest.js` |
| LX | `.../lx/latest.js` |
| JuheApi | `.../juhe/latest.js` |
| SixYin | `.../sixyin/latest.js` |
| ikun | `.../ikun/latest.js` |
| 加速镜像（同上，供 GitHub 受限用户） | `https://gh-proxy.org/raw.githubusercontent.com/pdone/lx-music-source/main/<name>/latest.js` |

## 6. 未验证
- 320k / flac / flac24bit 档位（本次只测 128k）
- kw / tx / wy / mg 四个平台的取链
- 长时间稳定性（单次采样）
- 源脚本再分发授权（内置形态为"内置 URL"，规避）
---

## 7. 结论修正（2026-11-15 追加，重要）

**上表 huibq 的"✅ 直链可用"是假阳性。** 补测内容级校验后发现：该 URL 是 **10 秒试听片段**（MPEG2 LayerIII 128kbps 24kHz mono，158,253B），而非歌曲（269s）。

### 修正后的真实结果
| 路径 | 判定 | 证据 |
|---|---|---|
| **kw → huibq（同平台）** | ✅ **完整可播放** | 4,317,292B ／ **270s vs 歌曲 269s** ／ 128kbps 44.1kHz |
| kg → huibq（跨平台映射到酷我 CDN） | ⚠️ 仅 10s 试听 | 158,253B ／ **10s vs 269s** |
| kg → changqing | ❌ 源站 522，0 字节 | — |
| kg → sixyin | ❌ 缓存过期（脚本自报需更新） | — |
| kg → ikun | ❌ 不支持 kg | — |
| kw → ikun | ❌ 上游不可达 | — |

### 三条硬规则（已写入 TRD §7.6）
1. 取链判定必须含**内容级校验**（真实时长 vs 歌曲时长，差 >5s 判无效）。
2. **补足优先同平台**；跨平台映射必须额外校验（常见只给试听）。
3. 缓存会过期，"源更新"是必需能力而非可选项。

> 教训记录：只看 HTTP 状态码会把"10 秒试听"当成成功。这是本项目第一次因"验证不彻底"差点误报，已用全帧扫描补上。
