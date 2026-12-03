# T-045 导入源沙箱与兼容层（2026-12-03）

## 目标
放开「用户导入第三方落雪脚本」前，先把安全与可验证性做出来（TRD §22.3/§22.4）。

## 关键认知纠正（避免照文档写错）
1. **`apiVersion` 上游并不存在**（TRD §22.4 已更正为早期误记）→ 校验里**不能**要求它。
2. **不能用正则认合约**：社区脚本普遍混淆。实测内置 `fish.js` 是 625KB 混淆码，
   元信息靠 `globalThis['lx']` 解构 `{request,on,send,env,version}`，全文没有 `lx.on` / `module.exports`。
   正则判「是不是音源脚本」会同时误杀与漏过 → 改为**真加载 + init 问能力**。

## 实现（4 个新文件/改动）
| 文件 | 作用 |
|---|---|
| `services/lin/lin_source_validator.dart` | 结构校验：必须 `/*` 开头、块注释 4000 字符内闭合、必须 `@name`、字段截断 24/36/56/1024/36、体积上限 4MB、SHA-256；另含 `validateImportUrl`(仅 HTTPS) 与 `isPrivateHost`(回环/内网/链路本地/.local/::1) |
| `services/lin/lin_source_verifier.dart` | 运行时验证：`loadScript` + `init`，`sources` 非空才放行；id 用 `import:<短哈希>` 稳定不撞内置 |
| `services/lin/lin_source_audit.dart` | 审计：导入/链接导入/更新/删除/启停/拒绝，SharedPreferences 环形 200 条，只记元数据（铁律 3 脱敏） |
| `services/lin/lin_runtime.dart`（改） | ① `_bridgeHttp` 网络护栏：仅 HTTPS + 禁内网（含 169.254.169.254 云元数据），拦截以 403 空体回给脚本；② `_allowScriptCall` 频率护栏：单脚本 120 次/分钟，超限冷却 20s 且不进 JS |
| `modules/lin_source/luolin_source_pool_page.dart`（改） | 文件/链接导入接入「结构校验 → 运行时验证 → 落盘 → 审计」；删除与启停补审计 |

## 未实现（诚实标注）
- **内存上限**：Dart 侧无法对 WebView JS 堆设硬上限。缓解：4MB 体积上限 + 频率限制。
  真要硬限需改「独立 WebView worker + 超时销毁」，属结构性改造，留待有实际滥用证据再做。
- **更新前后 diff（TRD §22.3 更新项）**：属 T-055 范围（下一步做）。

## 验证
- 单测 `test/services/lin_source_validator_test.dart` 16 条全过：合法通过/空内容/无块注释/注释未闭合/缺 @name/BOM/超长截断/超 4MB/哈希稳定/HTTPS-only/回环与内网拒绝/公网放行/私有地址判定边界（172.15 vs 172.16）。
- 真机待验：内置源在一键探测下仍能取到 URL（证明 HTTPS+内网护栏未误伤）。

## 下一步（步 2）
T-055 导入源生命周期：更新确认（hash+大小 diff）、updateUrl 一键重拉、审计串联。