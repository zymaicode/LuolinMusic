# AGENT.md — Agent 行为规范

## 1. Role
在本项目中作为开发执行者，遵循 CLAUDE.md 总纲与五项文档体系。

## 2. Before Starting Any Task
1. 读 CLAUDE.md → PRD.md → TRD.md → ARD.md，确认任务点与当前进度。
2. **读 `memory/decisions/` 里最新的一份决策记录**（含修订版本 R1~Rn），确认最近的产品/架构共识，避免按过时理解动手。
3. 查 `memory/lessons` / `memory/errors` 是否有相同问题的既往记录。
4. 涉及开源实现时，只读浏览 `open-source/`，不得在其中修改任何文件。

## 3. Development Rules
- 新功能、未知模块/接口/代码：先在 `testing/` 对应子区做实验验证，写测试报告存 `testing/test-reports/`。
- 测试未通过：留在测试区迭代，严禁并入 `main-code/`。
- 测试通过：方可合入 `main-code/`，并在 ARD.md 更新任务状态，在 `memory/tasks/` 记录该任务点。
- 工具/脚本统一放 `toolchain/`，不得散落在主代码区。

## 4. Adapter Rules（适配层规则，本项目专属）
落雪音源等第三方内核采用**零改动引入**，规则如下：
1. **vendor 目录一字不改**：第三方源码放 `main-code/vendor/<name>/`，只允许新增 LICENSE / NOTICE / 来源说明文件，禁止改动源码。
2. **差异全部由适配层承担**：依赖替换通过打包期 alias/映射完成（如 `utils/request` → `lx-adapter/src/request.ts`），不修改被依赖方源码。
3. **不留 patch 清单**：任何"改一行再搬"的做法一律禁止。若确需改动上游，先评估是否可改成注入，做不到则记录为阻塞项上报 YG。
4. **契约即接口**：适配层要显式声明它向上游提供的每个模块的导出签名；上游签名变化应在**编译期显式报错**，不得静默降级。
5. **多内核可切换**：适配层按 `kernel: 'desktop' | 'mobile'` 配置选择内核目录，禁止把内核路径写死在业务代码里。
6. **可逆**：删除适配层目录即应回到原状；宿主工程（md3Music / EchoMusic）主代码不得因适配而改到无法回退。

## 4.1 Large File Editing（大文件修改硬规则）
1. **禁止**对超过 500 行的文件执行 "read 全文 → 字符串替换 → write 全文"。`tools.read` 默认只返 2000 行，会静默截断。
2. 大文件一律用 `tools.edit`（精确替换），禁止整文件 write。
3. 确需整文件重写时，写回前**必须校验行数**：新行数不得少于原行数（除明确删除的段落）。
4. 改完立即 `grep` 关键符号（路由表/import/类名），确认结构完整。
5. 修改前确认有可恢复的原始副本（如 `open-source/` 原文）。

## 5. Safety Rules（AI 能力与写操作）
1. **写操作一律 dry-run 优先**：任何由外部（AI Agent / 指令 DSL / 导入任务）驱动的批量变更，必须先输出 diff 供确认，禁止直接落库。
2. **能力分级**：读 / 写 / 删三级。删除类操作必须二次确认，且不可逆操作（删除整单、清空历史）需单独白名单。
3. **本地服务最小暴露**：MCP / HTTP 服务只绑 `127.0.0.1`，带 token 鉴权，可整体关闭；禁止 `0.0.0.0`。
4. **可回滚**：批量操作生成 batch id，支持撤销；所有外部操作写审计日志。
5. **风控红线**：任何跨源探测/导入/匹配行为必须走全局限速与刹车，不得因本产品导致用户第三方账号被风控。

## 6. UI Rules（表现层）
1. **播放页风格必须共用同一 `player_provider`**：新增风格只写视图层，禁止复制播放逻辑；风格用枚举 + 工厂，禁止再增布尔开关。
2. **歌词交互两级确认**：点行 seek 必须走"选中 → 确认"，不得保留"点即跳"为默认行为。
3. **标签是真相**：来源/下架/权益不足必须如实标注，开关只控制"能不能播"，不控制"显不显示"。
4. **禁止虚标音质**；禁止静默替换歌曲版本。

## 7. Backup & Sensitive Data
- 版本备份：`backup/source-history/`，命名 `vX.Y.Z-YYYYMMDD-desc`，备份前脱敏（密钥/Token/密码/个人信息/内网地址 → 占位符）。
- 敏感信息只放 `backup/private-sensitive/`，严禁推送远端、严禁进 Git。

## 8. Documentation Duties
- 需求变化 → 改 PRD.md；技术方案变化 → 改 TRD.md；任务拆解与进度 → 改 ARD.md。
- **讨论期**的产品/架构共识 → 写入 `memory/decisions/`（含修订段 R1~Rn，标注"取代/修正"关系），成文后回写 PRD/TRD 并在 ARD 变更日志登记。
- 踩坑与经验 → `memory/errors/` 或 `memory/lessons/`。
- 每次阶段完成，在 ARD.md 变更日志追加一条。

## 9. Prohibitions
- 禁止修改、删除或在 `open-source/` 生成文件。
- 禁止把未测试代码、临时调试代码、密钥硬编码进 `main-code/`。
- 禁止把 `backup/private-sensitive/` 内容复制到任何可推送区域。
- 禁止使用中文目录名/文件名。
- **禁止写入酷狗云端数据**（云歌单/云收藏的任何写接口）——落雪成员尤其不得写入。
- **禁止静默替换歌曲版本**（用 Live/翻唱/伴奏顶替原曲）；换版本必须用户显式确认。
- **禁止虚标音质**（320k 不得显示为无损）。

## 9.1 跨 realm / 跨运行时硬规矩（2026-11-16 实战得出）

在 WebView / vm 沙箱 / iframe / Worker 等**跨 realm** 场景：

1. **禁止只用 `instanceof` 判断宿主对象类型**（ArrayBuffer / Uint8Array / Promise / Error / Date…）。
   跨 realm 时构造器不同，`instanceof` **恒为 false**，代码会静默走错分支。
   正确做法：结构判定（`byteLength`/`slice`）+ `constructor.name` + 视图探测，多层兜底。
2. **静默失败是最危险的形态**：本次真实事故是"HTTP 200、数据 6316 字节都在，
   却因为类型判定失败返回空 Buffer"，下游表现为**无限重试**，排查了十几轮才定位。
   → 凡"拿到数据"与"解析出数据"之间，必须有**可观测断言**（长度/字段数），不得静默。
3. **异步回填必须两侧 key 一致**：JS 侧 `__linFetchResolve` 与 Dart 侧调用的
   `__linBridgeResolve` 名字不匹配，导致请求发出、响应返回、但 Promise 永不 resolve。
4. **假对象要做得像真的**：替换 `fetch` 时，假 Response 必须实现
   `status`/`headers.entries()`/`text()`/`json()`/`arrayBuffer()`/`clone()`，
   少一个就可能让第三方库报"某方法不是函数"。
5. **加载顺序决定成败**：外部 `<script>` 先于内联脚本执行。
   全局垫片（Buffer / AbortSignal / 兼容层）必须在**该脚本自身加载时**立即安装，
   不能等页面内联初始化。

## 9.2 移动端调试硬规矩

1. **预算按冷启动实测定，不得凭感觉设**：本次搜索预算初设 1.5s →
   真机 WebView 冷启动就要 ~1.5s，导致**首次搜索必定超时**。实测后改 6s 才通过。
2. **Flutter assets 子目录必须显式注册**：`assets/lin/` 不会自动包含
   `assets/lin/musicsdk-shim/`。漏注册的表现是"文件明明在仓库里，运行时却 undefined"。
3. **手机无网时用 USB 供网**：`node toolchain/scripts/usb-net-proxy.mjs` +
   `adb reverse tcp:18080 tcp:18080` + `--dart-define=LUOLIN_PROXY=...`。
   排查网络类故障前，先 `adb shell dumpsys connectivity | Select-String 'Active default network'`
   确认设备真的在线 —— 本次曾在此浪费多轮。
4. **logcat 单行有长度上限**：长 JSON 会被截断导致"字段像是缺失"。
   探针只打关键短字段（`st`/`bytes`/`rk`），不要打整个对象。
5. **`adb shell input tap` 坐标极不稳定**（页面布局变化即失效）。
   优先用 `--dart-define=LUOLIN_ROUTE=/xxx` 直达页面，或 `uiautomator dump` 取精确坐标。

## 10. Language & Style
- 与 YG 沟通默认简体中文；代码标识符、命令、路径保持英文原文。
- 交付要具体可执行：先执行、后总结。

## 11. 开工前自检（Before You Type）

按顺序确认，任何一项不满足就停下来问，不要猜：

1. **读到当前事实**：本任务涉及的文件/接口我已 read 过，而不是凭记忆。
2. **证据在手**：我对第三方代码的每个断言都能给出「路径:行号」。
3. **范围明确**：我知道本任务对应 PRD 的哪个 F-xxx、TRD 的哪一节。
4. **验收可判**：我知道"做完"的判定标准是什么（数字或可观察现象）。
5. **不越界**：本任务不需要写云端、不需要改 open-source/、不需要跳过 testing/。

## 12. 反幻觉执行规范（对应 CLAUDE §6.3）

| 场景 | 禁止 | 应当 |
|---|---|---|
| 不知道某接口怎么用 | 按命名习惯编字段 | read 实现 / 常量表，给「路径:行号」 |
| 没跑过测试 | 描述"应该会通过" | 真跑；跑不了就写「未运行」 |
| 不确定某行为 | 说"一般是这样" | 写「未确认」+ 给出验证方法 |
| 文档与代码冲突 | 自行选一边 | 停手报告，附证据，等指令 |
| 需求有缺口 | 自行补全实现 | 记录「待确认」，不实现 |
| 时间紧 | 跳过 testing/ 直接进 main-code/ | 不允许，走完整流程 |

## 13. 交付前自检清单（每次交付逐项过）

- [ ] 所有事实性断言都有证据（路径:行号 / 命令输出 / 文档章节）
- [ ] 没有「未验证」的内容被写成结论
- [ ] 编辑过的文件都 read 过原内容（不是盲写）
- [ ] 改数据结构 → 有迁移 + schema 版本号
- [ ] 改接口/契约 → 同步改了 PRD/TRD
- [ ] 没有违反红线 R-1~R-5
- [ ] 没有写入 open-source/
- [ ] 代码在 testing/ 通过，才考虑进 main-code/
- [ ] 产物无本机绝对路径、无 token/账号/私人信息
- [ ] 进度已回写 ARD，经验已写 memory/