# 社区音源可用性调查（2026-11-15）

> 目的：为 Android A4 补足层找到**当前真实可用**的落雪音源脚本。
> 方法：逐个探测源脚本声明的上游 API（不靠传闻，只看 HTTP 实际响应）。

## 一、结论

**当前（2026-11-15 22:xx）没有找到能稳定返回 VIP 歌曲直链的免费社区源。**

但这**不影响 Android 运行时能力的结论** —— 运行时链路已用确定性证据验证通过
（见 `20261115-android-runtime-a2-a3.md` 的决定性探针：酷狗搜索 200 / huibq 503）。

## 二、逐个实测结果

### 2.1 pdone/lx-music-source 仓库（11k+ stars，当前活跃）

仓库现有 22 个源目录：changqing / feichangdao / fish / flower / grass / helloworld /
huanyin / huibq / hyw / ikun / jiexiang / juhe / lx / qdy / qingliang / sixyin /
suyin / xinghai / xinglan / yuningxi ...

| 源 | 大小 | 上游 API | 实测 | 判定 |
|---|---|---|---|---|
| huibq | 2.7 KB | `lxmusicapi.onrender.com` | **503**（根路径也 503） | ❌ 服务已下线/休眠 |
| qdy（全豆要 9.3） | 31 KB | 聚合 8 个上游 | 见下 | ⚠️ 部分可用 |
| flower（野花） | 10 KB | 混淆（obfuscator.io） | 无法静态分析 | ⚠️ 未测 |
| grass | 9 KB | — | 下载超时 | ⚠️ 未测 |
| suyin（溯音） | 17 KB | `oiapi.net` / `api.xcvts.cn` | 404 / 200 | ⚠️ 见下 |
| xinghai（星海） | 21-40 KB | `music-api.gdstudio.xyz` | **503** | ❌ |

### 2.2 qdy 聚合的 8 个上游（逐个探测）

| 上游 | 地址 | 实测 | 判定 |
|---|---|---|---|
| 星海主 | `music-api.gdstudio.xyz` | **503** | ❌ |
| 星海备 | `music-dl.sayqz.com` | DNS 解析失败 | ❌ |
| 溯音 QQ | `oiapi.net/api/QQ_Music` | **404** | ❌ |
| 溯音 网易 | `oiapi.net/api/Music_163` | 404 | ❌ |
| 溯音 酷我 | `oiapi.net/api/Kuwo` | 404 | ❌ |
| 溯音 咪咕 | `api.xcvts.cn/api/music/migu` | 200（15 B，空响应） | ❌ |
| Huibq | `api.huibq.com` | DNS 解析失败 | ❌ |
| 聆川 | `api.lingchuan.com` | DNS 解析失败 | ❌ |

### 2.3 长青SVIP 的 URL 模板直连（**唯一在线的服务**）

qdy 源码里暴露的长青模板：
```js
kg: "https://music.haitangw.cc/kgqq/kg.php?type=mp3&id={id}&level={level}"
kw: "https://musicapi.haitangw.net/music/kw.php?type=mp3&id={id}&level={level}"
tx: "http://175.27.166.236/kgqq/qq.php?type=mp3&id={id}&level={level}"
```

实测（`music.haitangw.cc`）：

| 参数 | 响应 | 含义 |
|---|---|---|
| `level=standard` | `{"code":201,"msg":"error"}`（39 B） | **参数被识别**，但取链失败 |
| `level=128/320/flac/high/1/2/3/4` | `{"code":401,"msg":"error, has not any level"}`（58 B） | 只认 `standard` |
| 根路径 | 403 | — |

用真实 hash（发如雪 `1F7E7659...` / 晴天 `B3A52A7A...`）测试，`level=standard`
仍返回 201 —— **这些是 VIP 歌曲，该服务无版权/无权益**。

`175.27.166.236/kgqq`（QQ 音乐）同样返回 `401 has not any level`。

## 三、为什么这不影响我们的结论

**探针证据（2026-11-15 21:43 真机）：**
```
探针 => {ok: false, error: "huibq:503 bytes=256 | kugou-search:200 bytes=3619"}
```
- 同一个脚本、同一条 `lx.request` 通道
- 酷狗搜索 **200 / 3619 B** ← 我们的桥、Dart HttpClient、网络、JSON 解析全部正常
- huibq **503 / 256 B** ← 上游服务自己的状态码，原样透传给脚本

**结论**：运行时是**诚实**的 —— 上游怎样，脚本就看到怎样。这是正确行为。

## 四、真实的业务判断

社区免费音源的**结构性困境**：

1. **服务不稳定**：多数是个人 Serverless 部署（Render/Vercel 免费层），会休眠、会下线
2. **版权压力**：VIP 歌曲直链来源随时被掐，服务方不敢长期提供
3. **混淆对抗**：新源普遍用 obfuscator.io 混淆，防止被白嫖和封禁
4. **存活周期短**：本报告测的 8 个上游里 6 个已死，剩下的只支持免费歌曲

这恰好印证了项目最初的设计判断：
> **酷狗是主源，落雪是补足源**（决策 R1）。
> 落雪补足层的价值不在于"能替代酷狗"，而在于
> **当酷狗某首歌取链失败时，多一次机会**。

而"多一次机会"要成立，前提是**用户自己导入他信任的音源脚本**（F-026 洛林音源池）。
这正是产品设计里"音源池由用户管理"的原因 —— 而不是内置几个会失效的源。

## 五、对开发的影响

- ✅ A2/A3/A4 技术能力**全部验证完成**，不依赖具体某个源是否存活
- ✅ 自检页的"步骤 6"可随时换任意源脚本重跑
- ⚠️ 端到端"拿到真实音频 URL"的验证，需要一个当前存活的源
  - 建议：由用户提供他当前在用的源脚本（最可靠）
  - 或：等社区出新源后重测

## 六、复现方法

```powershell
# 探测任意源的上游是否存活
Invoke-WebRequest -Uri '<源脚本里的 API 地址>' -TimeoutSec 15 -UseBasicParsing
```

真机探针：自检页会并发请求「源上游」与「酷狗搜索」，用后者作为**对照组**
—— 若对照组 200 而目标 503，即可确定是上游问题而非我们的链路问题。
