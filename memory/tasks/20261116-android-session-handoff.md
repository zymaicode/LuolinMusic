# 会话交接 · 2026-11-16 23:37（T-085 完成后更新）

> 给下一个会话看。**先读 CLAUDE.md §8，再读本文件，然后读 ARD.md §3/§7。**

## 一、当前一句话状态

**Android 端内核全链路跑通：能搜、能并列展示、点洛林条目按洛林源取链（T-085 ✅）。下一个大件是全源面板 F-015 / v0.1.0 量化验收。**

> 2026-11-17 M3 v0.1.0 功能完成：健康度改内容级探测（T-088）+ F-015 全源可用性面板（T-024），真机验证通过。下一阶段：跑 PRD 10.1 量化验收矩阵。详见 memory/tasks/20261117-M3-source-health-panel.md。
> **2026-11-17 T-087 完成**：网上实测筛选并内置 3 个稳定源（星澜/星海/HelloWorld），移除失效 huibq，真机冷启动加载 3/3。详见 memory/tasks/20261117-T-087-stable-sources.md 与 testing/test-reports/20261117-community-sources-live.md。
> **2026-11-16 T-086 完成**：冷启动自动加载已启用洛林源（LuolinSourceBootstrap 挂 runBootstrap），修复「冷启动点洛林条目必失败'无启用的源'」。真机 loaded 1/1。剩余无法播放是 huibq 上游 503（T-081 生态问题）。见 memory/tasks/20261116-T-086。
> **2026-11-16 T-085 完成**：洛林播放取链全链路接通，真机验证 next 连锁 51→0、跨源借用 3→0。
> 详见 memory/tasks/20261116-T-085-lin-playback-resolve.md 与 memory/errors/20261116-t085-god-object-multisite.md。
> 下文「三、下一个动作 T-085」「四/五」中的 T-085 相关内容已过时，仅保留历史教训参考价值。

## 二、已完成（本会话，全部真机验证）

| 任务 | 内容 | 铁证 |
|---|---|---|
| T-076 构建环境 | Gradle 9.5.0 / AGP 9.3.1 / NDK 28.2 / Flutter 3.50 | app-lite-debug.apk 182MB 可装可跑 |
| T-077 A2 | WebView 承载 `lx.*` | 契约 11/11；inflate 与 node:zlib 逐字节一致 |
| T-078 A3 | 取链链路 | 真实 hash `B3A52A7A958BF0AED0EBFBA2E9A818B7` |
| T-079 crypto | 纯 JS MD5 + Rust aes/rsa | 17/17 与 Node 一致 |
| T-080 A4 | 源治理层（并列 + 独立熔断） | LuolinSourceService，真机通过 |
| T-082 A-2' | musicSdk 打包进 WebView | kg 151ms / kw 486ms / tx 733ms / mg 618ms |
| T-083 A-3 | 双源并列展示（搜索侧） | 82 条 / 891ms / **100% 带 sourceTag** |
| T-084 主导航 | 洛林音源 = 第 6 个主页面 | 6 Tab，标题左对齐无返回键 |
| T-044 F-026 | 音源管理页 | 727 行，独立一等公民 |

## 三、下一个动作（P0，只此一件）

**T-085：洛林条目的播放取链按 `sourceTag` 分流。**

现状问题：搜索出来的洛林条目（`Song.sourceTag = 'lin:kg:kg'`）点击后
**仍走酷狗的 `/song/url`** —— 这是跨源借用，属语义错误。

期待：
```
sourceTag == null 或 'kugou'  →  KugouApiClient().getSongUrlWithFallback(...)
sourceTag == 'lin:kg:kg'      →  LuolinSourceService.instance.resolve('kg', ...)
```

落点：`testing/android-host/md3Music/lib/providers/player_provider.dart`
（切链入口 `_resolvePlaybackUrlImpl` 附近，**先 read 再改**，该文件很大）。

## 四、已知坑（别再踩）

### 跨 realm 类型判定（最坑）
`v instanceof ArrayBuffer` 在 WebView / vm 沙箱里**恒为 false**
→ 静默返回空 Buffer → `JSON.parse('')` 失败 → musicSdk 无限重试。
用了四层结构判定才修好。详见 `AGENT.md §9.1`。

### 预算要实测
搜索预算初设 1.5s → 真机冷启动就要 ~1.5s → **首次搜索必定超时**。
改 6s 后才 284~889ms 通过。

### flutter assets 子目录
`assets/lin/` 不包含 `assets/lin/musicsdk-shim/`，必须显式注册。
漏了的表现是"文件在仓库里，运行时却 undefined"。

### 手机没网
`node toolchain/scripts/usb-net-proxy.mjs` + `adb reverse tcp:18080 tcp:18080`
+ `--dart-define=LUOLIN_PROXY=http://127.0.0.1:18080`。
**排查任何网络故障前，先确认 `adb shell dumpsys connectivity | grep 'Active default network'`。**

### 大文件
`app.dart` 曾被截断（3773→1008 行），靠 `open-source/` 救回。
>500 行只用 `edit`，禁止整文件重写（`AGENT.md §4.1`）。

## 五、两个待用户决定

1. **主导航图标**：现用 `Icons.travel_explore`。要换 `hub`/`cable`/`tune` 说一声。
2. **来源分段标题**：现在用徽章标源（「洛林·KG」小标签）。是否再加
   「酷狗结果 / 洛林结果」两个 section header？

## 六、构建命令

```powershell
Get-Process java -EA SilentlyContinue | Stop-Process -Force -EA SilentlyContinue
$init='C:\Users\ZYM\.gradle\init.gradle'; $bak="$init.luolin-disabled"
if (Test-Path $init) { Move-Item -Force $init $bak }
$env:FLUTTER_STORAGE_BASE_URL='https://storage.flutter-io.cn'
$env:PUB_HOSTED_URL='https://pub.flutter-io.cn'
$env:ANDROID_HOME='E:\AndroidSDK'; $env:ANDROID_SDK_ROOT='E:\AndroidSDK'
cd 'E:\vibe coding\ll music\testing\android-host\md3Music'
& 'E:\dev\flutter\bin\flutter.bat' build apk --debug --flavor lite --dart-define=LUOLIN_PROXY=http://127.0.0.1:18080
if (Test-Path $bak) { Move-Item -Force $bak $init }
```

- `--dart-define=LUOLIN_ROUTE=/lin_selfcheck` → 直进 11 步自检页
- `--dart-define=LUOLIN_ROUTE=/lin_sources` → 直进音源页
- 不传 → 正常入口（6 Tab）

## 七、资产归属（别搞混）

- `open-source/` **只读**
- `testing/android-host/md3Music/` = 宿主副本，**gitignored**（构建产物太多）
- `testing/lin-android/` = 可版本控制的镜像（lib + assets 同步过来）
- `HOST-CHANGES.md` = 宿主全部改动的重建清单，**已入库**（git add -f）

## 八、Git

```
13ab8bc feat(android): 洛林音源提升为主导航第 6 个主页面
28df68c feat(android): A-3 双源并列展示（R35 方案 A）真机通过
04039f8 fix(android): A-2 达成 —— 真机 4/4 平台搜索成功
```
`13ab8bc` **已提交但未推送成功**（Recv failure，网络问题），下个会话先 `git push`。
