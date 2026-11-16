# T-086 冷启动自动加载洛林源（2026-11-16）

## 用户现象
「洛林源的歌曲无法播放，显示无法获取播放链接」。

## 诊断（全带证据）
1. 真机日志：`[LinPlay] 失败 none: 无启用的源支持 tx/128k`。
2. 该文案来自 luolin_source_service.dart:220-224 —— candidates 为空，即 enabledScripts 空。
3. enabledScripts 只在 loadScript() 填充；真正调用者是音源页 _probe（luolin_source_pool_page.dart:173-175），**只有进音源页才加载**。冷启动后没进过 → 取链服务空。
4. 内置源 assets/lin/sources/huibq.js 存在，但 API_URL=lxmusicapi.onrender.com 已 503（T-081）。
5. 架构事实：落雪内置源只搜索不取链，取链 100% 依赖 user_api 脚本（TRD §22.6 / R24）。

## 修复
- 新建 lib/services/lin/luolin_source_bootstrap.dart：扫描内置 asset + 导入目录 → 按 luolin_source_disabled 过滤 → loadScript 所有启用源。与音源页同 id/目录/key，幂等。
- main.dart runBootstrap() 里 unawaited 挂载（不阻塞首帧，与 KugouApiServer.start 同模式）。
- 失败文案：`LinFailKind.none + '无启用的源'` → 「未配置洛林取链源」（可操作提示），其余按原分类。
- 未改巨大的音源页（727行），避免风险；两处 loadScript 幂等（Set + 覆盖 _caps[id]）不冲突。

## 真机验证（红米/Android13）
- 冷启动：`[Lin] loaded: builtin:huibq -> kw,kg,tx,wy,mg` + `[LinBoot] 完成：加载 1/1 个源，失败 0`。
- 点洛林条目：从「失败 none: 无启用的源」变为「失败 srv: unknow error」+ `[Lin] builtin:huibq tx/128k 失败` —— 真实发起取链，0 条'无启用的源'，LinPlay 仍 2 条无刷屏无 next 连锁。
- flutter analyze 0 error/0 warning；APK 构建安装成功。

## 重要结论
代码层面问题全部修好。剩余「无法播放」是 huibq 上游 503（T-081 生态问题）——要有当前可用的取链源才能真正出声。这不是 T-085/T-086 的缺陷。

## 关联
- 任务见 ARD T-086；前序 T-085 见 memory/tasks/20261116-T-085-lin-playback-resolve.md
- 架构依据 TRD §22.6 / §22.7；决策 R24/R25/R26