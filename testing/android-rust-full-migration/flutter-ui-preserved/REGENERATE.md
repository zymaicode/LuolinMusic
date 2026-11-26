# UI 还原载体再生脚本

本目录的 lib/ assets/ android/ test/ third_party/ 从 testing/android-host/md3Music/ 原样复制（UI 100% 还原基线）。
为避免重复入库，这些目录不提交。用以下命令再生：

```powershell
$src='testing/android-host/md3Music'
$dst='testing/android-rust-full-migration/flutter-ui-preserved'
robocopy "$src\lib" "$dst\lib" /E /XD rust
robocopy "$src\assets" "$dst\assets" /E
robocopy "$src\android" "$dst\android" /E /XD build .gradle
robocopy "$src\third_party" "$dst\third_party" /E /XD build target
```

再生后应用本仓库记录的 2 处改动：
- lib/main.dart: +2 行 FRB 初始化（import src/rust/frb_generated.dart + await RustLib.init()）
- lib/providers/song_match_provider.dart: normalizeForMatch/bigramSimilarity 改调 rust_api（带 useRustLogic kill switch）
- FRB 生成物在 lib/src/rust/、rust/、rust_builder/（这些入库）。