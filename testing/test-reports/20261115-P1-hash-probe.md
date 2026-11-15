# 20261115 P1-a：酷狗 hash 跨接口通用性（首轮实测）

> 状态：**部分完成**。接口层证据充分；端到端（落雪 hash → 概念版取链）**未验证**。
> 执行人：lead ｜ 请求数：2 次（间隔 >1s，匿名无账号）

## 1. 结论摘要

| 判定 | 结论 | 依据强度 |
|---|---|---|
| hash 是**文件级**标识（一个音质一个 hash） | ✅ 已证实 | 强（真实响应） |
| 两套实现都把 `hash` 作为取链入参 | ✅ 已证实 | 强（源码行号） |
| 端到端「落雪拿到的 hash 能直接被概念版接口取链成功」 | ⚠️ **未验证** | 需要签名实现后才能测 |

## 2. 真实请求与响应（脱敏后原样记录）

请求（端点出自 `lx-music-desktop/src/renderer/utils/musicSdk/kg/musicSearch.js:12`）：

```
GET http://songsearch.kugou.com/song_search_v2?platform=AndroidFilter&iscorrection=1
    &keyword=晴天%20周杰伦&hifiquality=0&pagesize=3&PrivilegeFilter=0&page=1
UA: Mozilla/5.0 (Windows NT 10.0; Win64; x64)
```

响应：`HTTP 200`，`error_code=0`，`data.total=401`，`data.lists=3`

| 曲目 | 时长 | 128k hash | 320k hash | flac hash | flac24bit hash | Audioid | MixSongID |
|---|---|---|---|---|---|---|---|
| 晴天 / 周杰伦 | 269 | B3A52A7A958BF0AED0EBFBA2E9A818B7 | 1B56126A8A03924F1DD066259C095CBC | 0A69169202DE95AAF24A9944CCF0730D | D667BC5EE93F201126697CB3BA745009 | 20505418 | 32100650 |
| 晴天 (Live) / 周杰伦 | 299 | EB2CD30DD7258994F008E6DBDCE79024 | CC22843C0A43BD2AA4FC9B232EBEC426 | 5ECE2E016176D99FC45B32B228370F88 | 45787FFD91AF603DE04272D3CE6C230A | 244283 | 68426443 |
| 晴天 (Live) / 周杰伦 | 134 | A925B6F4818F1F73FFD6B7E146010046 | (空) | (空) | (空) | 92249117 | 290593747 |

第二次请求（延迟采样）：

```
GET ...keyword=海阔天空%20Beyond&pagesize=5...
HTTP 200  latencyMs=365  total=380  first=海阔天空 / BEYOND / 324s
```

## 3. 概念版侧证据（源码，非推测）

`md3Music/lib/services/kugou_api/kugou_api_client.dart`：

- `1070`：函数签名 `String hash, {...}`
- `1080`：请求参数 `'hash': hash.toLowerCase()`
- `1093 / 1154`：把 `hash` 传入取链流程

→ 两套实现都以 **32 位 hex 文件 hash** 作为入参，语义一致。

## 4. 对架构的三个直接影响

1. **候选池条目必须绑定音质**：`candidate = (member_uid, provider, hash, quality)`。同一首歌 4 个音质是 4 个不同 hash，切音质 = 换 hash，不是换参数。
2. **kg 源候选零匹配成本（接口层）**：概念版与洛林·酷狗共享 hash，无需跨源匹配即可复用候选。
3. **Live / 录音室天然可区分**：hash、Audioid、MixSongID、时长均不同 → 印证 R6 的 Recording 模型，且**不依赖标题解析**即可判为不同实体（比标题猜测更可靠）。

## 5. 未验证项（不得当成已通过）

- [ ] 落雪拿到的 hash 直接调概念版 `/song/url` 是否成功（需 md3 的签名算法）
- [ ] 4 个音质的 hash 是否与概念版返回的 hash 逐位相同（需一次概念版调用）
- [ ] P95 延迟（当前只有 1 个样本 365ms）
- [ ] 其余 5 个源（kw/tx/wy/mg/bd）的可用性（本次未测）
