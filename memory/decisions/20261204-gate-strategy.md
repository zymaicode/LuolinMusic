# 门禁策略：快门禁 + gate-full（2026-12-04，YG 授权「按你的想法来」）

## 结论
采用 **A 方案 + 准入门禁**：
- `toolchain/scripts/gate-check.ps1`（**40 秒**）保持不变：analyze 0 error + 4 个 lin 单测 + R-1 红线 + 文档版本。每次改动必须绿。
- `toolchain/scripts/gate-full.ps1`（**约 4 分半**）新增：跑全量 + 与 `toolchain/gate-known-failures.txt` 比对。

## 为什么不直接上 B（全量进门禁）
B 的前提是全量能绿。当前现实：
1. `full_player_landscape_controls_test.dart` 存在**真 flaky**（详见下）；
2. dart test runner 无 `--retry`（查过 `flutter test --help`），flaky 无法自动兜底。
强行把红的全量塞进门禁 = 门禁永久红 = 没人看，比没有门禁更糟。

## gate-full 的判定（关键设计）
| 情况 | 颜色 | exit |
|---|---|---|
| 全绿 | 绿 | 0 |
| 只有清单内失败 | 黄（逐条打印） | 0 |
| 出现清单外失败 | 红（打印差异） | 1 |
| 清单条目本次没失败 | 提示删掉（清单只许变短） | — |
| `-Strict`：整文件级条目单独复跑 | 不绿则红 | 1 |

**这条设计的价值来自本次经历**：之前 56 个潜伏失败无人知晓，正因为门禁只看 4 项。
现在清单让「已知」变得可见且有账，新增失败立刻红。

## flaky 排查记录（未定位，已记录）
`full_player_landscape_controls_test.dart`：
- 单独跑 70/70 全过（含 `--test-randomize-ordering-seed 1/7/42`、含 4 进程 CPU 打满）
- 全量并行时约一半概率翻车，**且每次失败的用例不同**（Zen 长按 / Zen 淡出 / AM 布局轮换）
- 已排除：墙钟依赖（长按走 AnimationController + 假时钟）、文件内顺序依赖、纯 CPU 负载、并发度（`--concurrency=4` 仍复现）
- 结论：根因待定位；用 `-Strict`（单独复跑必须绿）保证它不是真坏

## 翻 B 的条件
1. 上条 flaky 定位并修掉（或能证明是 runner 问题并隔离）
2. `gate-full -Strict` 连续两次通过
3. 届时把全量并入 `gate-check`，known-failures 清单退役

## 踩过的坑（脚本自身）
1. `'[E]'` 当正则是**字符类**（匹配字母 E），曾把上万行通过用例判成失败 → 用 `Contains`。
2. 对整段输出 `-split` 时，`\r?\n` 的转义在多层字符串处理中被劈成两行，脚本源都断了 → 改为**逐行 `Get-Content` 读日志**。
3. 带 `*>` 重定向时 `$LASTEXITCODE` 不可靠 → 从日志里的 `Some tests failed` 判定。
4. compact 报告器**不一定**打印 `Failing tests:` 段落 → 不能只靠那段枚举失败。