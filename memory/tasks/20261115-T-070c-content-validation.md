# 20261115 T-070c/T-071 内容级校验 + 内置源缓存

- 目标：① 固化内置源清单与缓存三态；② 把"可播放"判定从 HTTP 状态码升级为内容级。
- 做法：
  1. config/builtin-sources.json：4 个内置源（huibq/changqing/sixyin/ikun），仅存 URL + 镜像 + 已验证状态。
  2. runtime/source-manager.mjs：缓存优先 → 拉取（含镜像回退）→ 校验 → 落地；离线优雅降级。
  3. smoke-manager.mjs：冷启（清缓存）→ 热启（禁用网络）→ 离线无缓存 → 恢复。
  4. smoke-playable.mjs / smoke-platform.mjs：全帧扫描算真实时长，与歌曲时长比对（阈值 5s）。
- 结果：
  - 冷启 4/4 fetched；热启（网络禁用）4/4 cached；离线无缓存 4/4 missing 不崩溃。
  - **假阳性发现**：kg→huibq 只得 10s 试听（158KB），非完整曲。
  - **真实可用**：kw→huibq = 4,317,292B / 270s vs 269s / 128kbps 44.1kHz。
- 结论：补足优先同平台；跨平台映射必须校验时长；源更新是必需能力。
- 未验证：320k/flac/flac24bit、tx/wy/mg 平台、长时间稳定性。
