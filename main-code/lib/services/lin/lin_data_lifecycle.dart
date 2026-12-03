// [Luolin] T-039 数据生命周期（TRD §19）。
//
// 现状：各处的 TTL 是**分散**实现的——候选池 24h、健康历史只留 12 条、
// 审计 200 条、outbox 完成即删、黑名单 7 天。缺的是一个**统一清扫入口**：
// 没有它，这些规则只在「对应模块被访问时」才生效，长期不用就一直在盘上躺着。
//
// 本文件提供：
//   · `sweep()`：一次把该清的都清掉，返回报告（可单测、可打日志）；
//   · `startDaily()`：每日一次 + 启动一次（错开启动高峰）；
//   · 容量红线 `storageBudgetBytes`（50MB）：超了就打告警日志，供后续做强制压缩。
//
// 铁律 10（可逆）：删本文件 + 移除 startDaily 调用即回到「各模块各自管」。
import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/candidate_pool.dart';
import '../cloud/cloud_outbox.dart';
import 'lin_source_audit.dart';
import 'lin_source_blocklist.dart';

class LinLifecycleReport {
  int candidatesPruned = 0;
  int blocksPurged = 0;
  int outboxCompacted = 0;
  int ownBytes = 0;
  bool overBudget = false;
  bool get didAnything => candidatesPruned + blocksPurged + outboxCompacted > 0;

  @override
  String toString() => 'Lifecycle(候选-$candidatesPruned 黑名单-$blocksPurged '
      'outbox-$outboxCompacted 占用=${(ownBytes / 1024).toStringAsFixed(1)}KB '
      '超限=$overBudget)';
}

class LinDataLifecycle {
  LinDataLifecycle._();
  static final LinDataLifecycle instance = LinDataLifecycle._();

  /// 本项目自有持久化的总预算（TRD §19 提到 50MB 上限）。
  static const int storageBudgetBytes = 50 * 1024 * 1024;

  /// 本项目会写入 SharedPreferences 的键（只统计这些，不碰宿主其它数据）。
  static const List<String> ownKeys = <String>[
    'lin_source_audit',
    'lin_source_blocklist',
    'lin_source_registry',
    'cloud_outbox',
    'lin_source_registry',
    'health_history',
  ];

  Timer? _timer;
  bool _sweeping = false;

  /// 一次清扫。失败不抛（生命周期是旁路，不能影响主流程）。
  Future<LinLifecycleReport> sweep({DateTime? now}) async {
    final report = LinLifecycleReport();
    if (_sweeping) return report;
    _sweeping = true;
    try {
      // ① 候选池：过期直链/超限条目（内存态，可重建）
      try {
        report.candidatesPruned = CandidatePool.instance.prune();
      } catch (e) { debugPrint('[Lifecycle] 候选池清理失败: $e'); }

      // ② 歌曲×源黑名单：到期/长期未更新
      try {
        report.blocksPurged = await LinSourceBlocklist.instance.purgeExpired(now: now);
      } catch (e) { debugPrint('[Lifecycle] 黑名单清理失败: $e'); }

      // ③ 云操作队列：完成项 + 超期永久失败项
      try {
        report.outboxCompacted = await CloudOutbox.instance.compact(now: now);
      } catch (e) { debugPrint('[Lifecycle] outbox 清理失败: $e'); }

      // ④ 自有键体积（只做观测与告警，不擅自删用户数据 R-5）
      try {
        final prefs = await SharedPreferences.getInstance();
        var bytes = 0;
        for (final k in ownKeys.toSet()) {
          final v = prefs.getString(k);
          if (v != null) bytes += v.length;
          final list = prefs.getStringList(k);
          if (list != null) {
            for (final s in list) { bytes += s.length; }
          }
        }
        report.ownBytes = bytes;
        report.overBudget = bytes > storageBudgetBytes;
        if (report.overBudget) {
          debugPrint('[Lifecycle] ⚠️ 自有存储 ${(bytes / 1048576).toStringAsFixed(1)}MB '
              '超过预算 ${storageBudgetBytes ~/ 1048576}MB');
        }
      } catch (e) { debugPrint('[Lifecycle] 体积统计失败: $e'); }

      debugPrint('[Lifecycle] $report');
      // 审计留痕：清扫属于数据变更，便于排查「为什么某条数据没了」
      if (report.didAnything) {
        unawaited(LinSourceAudit.log(
          LinAuditAction.delete,
          sourceId: 'lifecycle',
          name: '数据生命周期清扫',
          detail: report.toString(),
        ));
      }
      return report;
    } finally {
      _sweeping = false;
    }
  }

  /// 启动一次（延迟，避开启动峰值）+ 每日一次。
  void startDaily({Duration initialDelay = const Duration(seconds: 25)}) {
    _timer?.cancel();
    Future<void>.delayed(initialDelay, () => unawaited(sweep()));
    _timer = Timer.periodic(const Duration(days: 1), (_) => unawaited(sweep()));
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}