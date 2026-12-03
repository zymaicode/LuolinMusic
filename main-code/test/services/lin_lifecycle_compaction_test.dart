// [Luolin] T-039 强化：超预算触发分级压缩。
// 用注入小预算代替真造 50MB（快且不占内存）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/services/cloud/cloud_outbox.dart';
import 'package:md3music/services/cloud/cloud_outbox_policy.dart';
import 'package:md3music/services/cloud/member_account_policy.dart';
import 'package:md3music/services/lin/lin_data_lifecycle.dart';
import 'package:md3music/services/lin/lin_source_audit.dart';
import 'package:md3music/services/lin/lin_source_blocklist.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LinSourceBlocklist.instance.debugReset();
    await CloudOutbox.instance.debugReset();
    await MemberAccountStore.debugReset();
    await LinSourceAudit.clear();
  });

  Future<void> seedAudit(int n) async {
    for (var i = 0; i < n; i++) {
      await LinSourceAudit.log(LinAuditAction.importFile,
          sourceId: 'src' + i.toString(),
          name: 'import ' + i.toString(),
          detail: 'x' * 200);
    }
  }

  test('未超预算不做压缩（compactLevel=0）', () async {
    await seedAudit(5);
    final r = await LinDataLifecycle.instance.sweep();
    expect(r.overBudget, isFalse);
    expect(r.compactLevel, 0);
    expect(r.compactedEntries, 0);
  });

  test('超预算 → 触发压缩并裁掉审计条目', () async {
    // 先临时把审计上限撑大，才能造出超预算场景
    await seedAudit(LinSourceAudit.maxEntries);
    final before = (await LinSourceAudit.recent(limit: 1000)).length;
    expect(before, greaterThan(0));
    final r = await LinDataLifecycle.instance.sweep(budgetBytes: 2000);
    expect(r.overBudget || r.compactLevel > 0, isTrue);
    expect(r.compactLevel, greaterThanOrEqualTo(1));
    expect(r.compactedEntries, greaterThan(0));
    final after = (await LinSourceAudit.recent(limit: 1000)).length;
    expect(after, lessThan(before), reason: '审计应被裁短');
  });

  test('压缩不碰用户资产：导入源注册与待处理队列保留', () async {
    final prefs = await SharedPreferences.getInstance();
    // 模拟用户资产
    await prefs.setStringList('lin_source_registry',
        List<String>.generate(50, (i) => '{"id":"s' + i.toString() + '","u":"' + ('y' * 100) + '"}'));
    await CloudOutbox.instance.enqueue(
        accountId: 'kg:u1', kind: CloudOpKind.addTrack,
        listId: '2', songId: 'song1', payload: 'p');
    final pendingBefore = await CloudOutbox.instance.pendingCount(accountId: 'kg:u1');
    expect(pendingBefore, 1);

    await LinDataLifecycle.instance.sweep(budgetBytes: 1);

    final reg = prefs.getStringList('lin_source_registry');
    expect(reg, isNotNull);
    expect(reg!.length, 50, reason: '导入源是用户资产，绝不能删（R-5）');
    expect(await CloudOutbox.instance.pendingCount(accountId: 'kg:u1'), 1,
        reason: '待处理操作是用户意图，不能清');
  });

  test('极端小预算：升到级别2仍不抛异常', () async {
    await seedAudit(30);
    await MemberAccountStore.record('s1', 'kg:u1');
    final r = await LinDataLifecycle.instance.sweep(budgetBytes: 1);
    expect(r.compactLevel, 2);
    expect(r.ownBytesAfter, greaterThanOrEqualTo(0));
  });
}