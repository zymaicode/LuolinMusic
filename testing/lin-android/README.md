# Android 端洛林运行时（测试区验证 + 资产镜像）

> **版本控制说明（2026-11-19）**：完整 Android 业务代码现在通过精细化 .gitignore 规则
> 纳入 git（`testing/android-host/md3Music/lib/` 等），本目录不再承担代码备份职责。
> 本目录保留：①洛林运行时资产镜像（assets/lin，与 host 同步）；②早期 A2 阶段的验证脚本与记录。
> 当前实际业务代码以 `testing/android-host/md3Music/lib/` 为准。

## 结构
```
testing/lin-android/
  assets/lin/lin-runtime.js   ← 纯 JS 版 lx.* 注入面（无 Node 依赖）
  assets/lin/runtime.html     ← WebView 承载页（注册 LinBridge 通道）
  lib/lin_runtime.dart        ← Dart 侧：WebView + 桥 + 调用入口
  verify-runtime.mjs          ← Node 侧契约验证（无需设备）
```

## 与 sidecar 版的差异（必须知道）
| 项 | sidecar(Node) | Android(WebView) | 原因 |
|---|---|---|---|
| 出网 | fetch 直连 | **经 Dart 桥** | WebView 受 CORS 限制 |
| Buffer | Node Buffer | Uint8Array + 自实现 base64 | 无 Node |
| zlib | node:zlib | **纯 JS inflate** | 无 Node；已验证与 zlib 逐字节一致 |
| crypto | node:crypto | Dart 桥（md5/aes/rsa） | 无 Node |
| 沙箱 | vm.createContext | Function 构造 + 白名单参数 | WebView 无 vm |

## 已验证（Node，真实输出）
```
$ cd testing/lin-android && node verify-runtime.mjs
PASS inflate/zlib 还原一致          ← 自实现 inflate 与 Node zlib 逐字节一致
PASS inflate/raw 还原一致
PASS b64 往返 / b64 与 Node 一致
PASS inited 过滤非法源 / qualitys 白名单过滤
PASS dispatch musicUrl / 带 type / dispatch lyric
PASS 负向非法URL被拒 / 负向无handler被拒
RESULT: pass=11 fail=0
```

## 未验证（需要设备）
- WebView 能否加载 assets 并注入 lx
- Dart 桥 http 转发是否生效
- 真实社区源脚本在 WebView 中能否取链
- 内存占用与后台被回收后的重建

## 下一步
1. 在 md3 宿主中注册 assets（pubspec.yaml 的 assets 段）
2. 构造一个最小测试页调用 `LinRuntime.instance.ensureReady()` + 加载 fixture 源
3. 用 adb logcat 观察日志
