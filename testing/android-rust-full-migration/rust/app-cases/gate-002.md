# unit-002 gate report

## 单元
SongMatchProvider.normalizeForMatch + bigramSimilarity（Dart → Rust）

## ground truth
自包含 Dart 脚本捕获 18 条 cases（app-cases/unit-002-cases.txt），含 unicode 陷阱（İ/ß/emoji/全角括号）、double 精确字符串。

## 修复的行为差异（逐字节）
1. İ(U+0130)：Dart toLowerCase → 'i'，Rust → 'i'+U+0307；port 先做 İ→i 映射。
2. double.toString：Dart 整数值带 .0（1→"1.0"），Rust Display 为 "1"；port 加 dart_double_to_string。
3. 录制噪声：cases 文件 CRLF 的 \r 在 case 侧归一化（不在 port 放宽）。

## gate 结果
- cargo test: 2 unit + 2 strict diff cases，全过（0 failed）。
- 严格 diff 18/18 cases 逐字节一致（含所有 unicode/浮点陷阱）。

## 状态
done。未接入 front door（wire 待后续 checkpoint）；Rust crate 在 rust/units/unit-002-song-match。