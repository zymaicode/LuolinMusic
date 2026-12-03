# T-055 导入源生命周期（2026-12-03）

## 目标
导入源的「存得住、管得了、更新可控」（TRD §22.3 更新行 + §28）。

## 关键设计决定
1. **脚本不自带 updateUrl**：实测 fish/星海 头部只有 @name/@version/@author/@homepage/@see，
   上游 LX Music 的更新来自社区源列表，不来自脚本。因此「能否检查更新」取决于**用户当初的导入方式**：
   - 链接导入 → 记录 `sourceUrl`，可检查更新
   - 文件导入 → 无来源地址 → 明确提示「无法检查更新，请重新以链接导入」
2. **禁止静默更新**（TRD 硬要求）：重新下载后必须弹差异摘要，用户点「更新」才落盘。
3. **更新也做运行时验证**：新脚本先 `loadScript+init` 通过才允许替换，避免「更新后反而不能用」。

## 实现
| 文件 | 作用 |
|---|---|
| `services/lin/lin_source_registry.dart` | 元数据注册表：sourceId → {sourceUrl, name, version, sizeBytes, sha256, importedAt}，SharedPreferences JSON map，坏数据降级空表 |
| `services/lin/lin_source_update_service.dart` | `check()`：下载→结构校验→运行时验证→生成 diff（版本/体积/哈希/平台）；`apply()`：写文件→更新注册表→写审计 |
| `modules/lin_source/luolin_source_pool_page.dart` | 导入（文件/链接）写注册表；删除清注册表；`_update()` 对导入源走「检查→弹窗确认→应用」 |

## 验证
- 单测 `test/services/lin_source_registry_test.dart` 7 条全过：记录读回、文件导入不可检查（且不发网络请求）、同 id 覆盖、删除、坏 JSON 降级、未知 id 不崩溃、落盘为可读 JSON map。
- 真机：APK 构建装机（更新流程交互需用户实际点按验证）。

## 下一步（步 3）
导入引导 UI：探活失败/无可用源时，把用户引导到「导入/更新」，而不是只显示红色健康度。