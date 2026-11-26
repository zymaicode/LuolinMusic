# GLOSSARY — 领域术语表

> whole-app.md 要求：原项目每个领域术语 + 含义 + Rust 侧名字。随单元迁移增补。

| 原术语 | 含义 | Rust 命名（待定） |
|---|---|---|
| sourceTag | 歌曲来源标记（酷狗=null / 洛林=lin:platform:platform） | 待 ADR-003 |
| Recording | 同一首歌的录音实体（recordingId + variant） | 待 |
| CandidatePool | 同曲不同源候选池（评分/TTL） | 待 |
| LinHealth | 音源健康度（成功率/熔断/待验证） | 待 |
| LinResolveTrace | 取链诊断（源/耗时/失败尝试） | 待 |