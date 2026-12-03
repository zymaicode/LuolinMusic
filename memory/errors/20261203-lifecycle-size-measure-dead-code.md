# 体积统计是死代码（2026-12-03，T-039 强化时发现）

## 症状
`LinDataLifecycle.sweep()` 的「50MB 超预算告警」从未触发过，
`overBudget` 永远 false，日志里 `占用=0.0KB`。

## 根因
```dart
final v = prefs.getString(k);          // k 存的是 StringList → 抛 TypeError
if (v != null) bytes += v.length;
final list = prefs.getStringList(k);
```
对同一个 key 先调 `getString` 再调 `getStringList`，前者对 List 类型键直接抛异常，
整段统计被外层 `try/catch` 吞掉 → `bytes` 保持 0 → 后续告警分支永不进入。

## 为什么一直没被发现
1. 异常被 catch 吞掉，只留一句 debugPrint，没人盯着看；
2. 没有单测（当时只测了 replace/trim 这类纯逻辑）；
3. 「告警没触发」在正常使用中不会表现为任何异常——它只是**静默地不工作**。

## 修法
```dart
final raw = prefs.get(k);              // Object?，按实际类型判断
if (raw is String) bytes += raw.length;
else if (raw is List) { for (final s in raw) if (s is String) bytes += s.length; }
```

## 防再犯
- 凡是「测量/统计」类代码，必须有单测造出**非零数据**并断言结果非零；
- `catch` 里不要只 debugPrint：至少要把失败计数暴露到报告里，否则死代码永远沉默。