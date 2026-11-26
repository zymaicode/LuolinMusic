# app-cases 说明

- `unit-00X-cases.txt`：Dart 引擎录制的 ground truth（逐字节）。
- `unit-00X-dump.dart`：录制脚本（自包含，可复现：`dart <file>`）。保留以便上游变更时重新 record。
- `gate-002.md` / `replay-001.md` / `replay-all.md`：gate 与 replay 结果。