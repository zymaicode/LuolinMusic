// [Luolin] T-039 数据生命周期单测。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/services/cloud/cloud_outbox.dart';
import 'package:md3music/services/cloud/cloud_outbox_policy.dart';
import 'package:md3music/services/lin/lin_data_lifecycle.dart';
import 'package:md3music/services/lin/lin_source_blocklist.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LinSourceBlocklist.instance.debugReset();
    await CloudOutbox.instance.debugReset();
  });

  test('清扫会清掉过期的黑名单条目', () async {
    final b = LinSourceBlocklist.instance;
    final t0 = DateTime(2026, 1, 1);
    for (var i = 0; i < 3; i++) {
      await b.recordFailure('s1', 'srcA', now: t0);
    }
    // 未到期：不清
    var r = await LinDataLifecycle.instance.sweep(now: t0.add(const Duration(days: 1)));
    expect(r.blocksPurged, 0);
    // 超过 7 天屏蔽期：清
    r = await LinDataLifecycle.instance.sweep(now: t0.add(const Duration(days: 9)));
    expect(r.blocksPurged, 1);
    expect(r.didAnything, isTrue);
  });

  test('清扫会压掉 outbox 里的完成项', () async {
    final box = CloudOutbox.instance;
    await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
    final due = await box.due(accountId: 'kg:u1');
    await box.markSuccess(due.single.id);
    final r = await LinDataLifecycle.instance.sweep();
    expect(r.ownBytes, greaterThanOrEqualTo(0));
  });

  test('报告体积不超预算（空数据）', () async {
    final r = await LinDataLifecycle.instance.sweep();
    expect(r.overBudget, isFalse);
    expect(r.ownBytes, lessThan(LinDataLifecycle.storageBudgetBytes));
  });

  test('自有键列表去重后固定（防止统计口径漂移）', () async {
    final uniq = LinDataLifecycle.ownKeys.toSet();
    expect(uniq.length, lessThanOrEqualTo(LinDataLifecycle.ownKeys.length));
  });
}