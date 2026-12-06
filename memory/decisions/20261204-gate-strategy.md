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
## 最终状态（2026-12-05 收口）

**已翻到 B：全量并入 `gate-check.ps1` 作为 Gate 5。**

前提条件全部达成：
1. 已知失败清单清空（两条都按根因修掉，不是糊过去）；
2. `gate-full -Strict` 连续两次 `FULL SUITE CLEAN`（189s / 195s）；
3. 升级后的 `gate-check.ps1` 实跑一次：**ALL GATES PASSED，222s**。

### 两条 flaky 的真因（都不是"环境问题"）

**A. `full_player_landscape_controls_test`（曾录成整文件级已知失败）**
原始日志的栈：`ListenStatsRecordService.onSongEnded → ListenStatsDb.insertRecord → sqflite 事务锁`。
sqflite 事务锁内部持有一个 **10s 定时器**；监听统计落库若恰在用例收尾时还在飞，就漏到下一个用例，
触发 `!timersPending`。这解释了全部三个谜团：为什么随机、为什么失败用例轮换、为什么全量更频繁。
修法：`_runPlayerTest` 在用例期间把 `ListenStatsRecordService.recordingEnabled` 置 false 并还原。
验证：该文件 **8/8 连跑绿**（此前约 1/8 失败）。

**B. `desktop_lyric_service_permission_test`（表现为 +1 后转 -1、零错误文本）**
`enable()` 在权限缺失时调 `showToast → Fluttertoast.showToast`，那是 fire-and-forget 的通道调用；
测试环境无 fluttertoast 插件 → `MissingPluginException` 丢进异步 zone。用例结束得早就被吞掉（所以"静默"），
结束得晚就在用例内炸开。
修法：按项目既有做法（另有 35 处测试同样处理）mock `PonnamKarthik/fluttertoast` 通道为 true。
验证：**15/15 连跑绿**。

### 教训（值得记住的三条）
1. **"随机失败"从来不是随机**：把原始日志的栈读出来，往往是某条异步链在收尾时还在飞。
2. **无输出的失败要换报告器**：compact/expanded 都不给详情时，先怀疑错误被 zone 吞掉，
   可用「让用例多等一会儿」把它逼进用例内，从而拿到栈。
3. **别用固定 sleep 同步跨进程状态**：用信号文件（release file）让释放时机由测试掌握。

### 门禁现在长这样
```
gate-check.ps1        222s   Gate1 analyze + Gate2 lin单测 + Gate3 R-1 + Gate4 文档版本 + Gate5 全量
                       -Fast 40s  只跑 Gate1~4（热循环用，提交前必须用完整版）
gate-full.ps1         190s   全量 + 已知失败清单比对 + -Strict（整文件级条目单独复跑必须绿）
gate-known-failures.txt       当前为空，留给将来确属外因的条目；规则：只许变短
```

**C. `windows_default_font_test`（同一族：+1 后转 -1、零错误文本）**
`ThemeProvider()` 构造里异步读 SharedPreferences（`_loadWindowsSettings → _loadThemeMode`），
该用例没设 mock 初值 → `MissingPluginException` 丢进异步 zone，随收尾时序随机爆。
修法：补 `SharedPreferences.setMockInitialValues({})`（项目惯例），并在末尾留 300ms 让异步链在用例内收尾。
验证：**10/10 连跑绿**。

### 第四条：环境会把门禁跑成"假红"
2026-12-05 一次完整门禁耗时 **818s**（平时 200~250s），期间 `full_player_narrow_layout` 4 例 +
`full_player_am_cover_flip` 1 例失败；机器空闲后重跑 **250s 全绿**。
原因是本机火绒（`HipsTray` / `HnTrustCircleService`）实时扫文件。
**判据**：Gate 5 耗时超过平时 2 倍时，先怀疑杀软/磁盘，再怀疑代码；重跑一次再定论。
