// [Luolin] T-015 outbox 单测：退避序列、折叠、账号隔离、刹车。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/services/cloud/cloud_outbox.dart';
import 'package:md3music/services/cloud/cloud_outbox_policy.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await CloudOutbox.instance.debugReset();
  });

  group('策略', () {
    test('退避序列 1s/5s/30s/5m/30m', () {
      final t = DateTime(2026, 1, 1, 12);
      expect(CloudOutboxPolicy.nextAttemptAfter(1, t)!.difference(t), const Duration(seconds: 1));
      expect(CloudOutboxPolicy.nextAttemptAfter(2, t)!.difference(t), const Duration(seconds: 5));
      expect(CloudOutboxPolicy.nextAttemptAfter(3, t)!.difference(t), const Duration(seconds: 30));
      expect(CloudOutboxPolicy.nextAttemptAfter(4, t)!.difference(t), const Duration(minutes: 5));
      expect(CloudOutboxPolicy.nextAttemptAfter(5, t)!.difference(t), const Duration(minutes: 30));
    });
    test('第 6 次失败即放弃', () {
      expect(CloudOutboxPolicy.nextAttemptAfter(6, DateTime(2026)), isNull);
      expect(CloudOutboxPolicy.nextAttemptAfter(9, DateTime(2026)), isNull);
    });
    test('403 永久失败；AUTH/RISK 永久且需暂停', () {
      expect(CloudOutboxPolicy.isPermanent(httpStatus: 403), isTrue);
      expect(CloudOutboxPolicy.isPermanent(failKind: 'AUTH'), isTrue);
      expect(CloudOutboxPolicy.isPermanent(failKind: 'RISK'), isTrue);
      expect(CloudOutboxPolicy.isPermanent(httpStatus: 500), isFalse);
      expect(CloudOutboxPolicy.shouldPauseQueue(failKind: 'AUTH'), isTrue);
      expect(CloudOutboxPolicy.shouldPauseQueue(httpStatus: 500), isFalse);
    });
  });

  group('队列语义', () {
    test('入队后可被当前账号取到（到点）', () async {
      final box = CloudOutbox.instance;
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack,
          listId: '2', songId: 's1', payload: 'x=1');
      expect(await box.pendingCount(accountId: 'kg:u1'), 1);
      final due = await box.due(accountId: 'kg:u1');
      expect(due.length, 1);
      expect(due.single.kind, CloudOpKind.addTrack);
    });

    test('同向重复入队幂等（不叠加）', () async {
      final box = CloudOutbox.instance;
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
      final changed = await box.enqueue(
          accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
      expect(changed, isFalse);
      expect(await box.pendingCount(accountId: 'kg:u1'), 1);
    });

    test('反向操作折叠：add 后 remove 净效果为零', () async {
      final box = CloudOutbox.instance;
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.removeTrack, listId: '2', songId: 's1');
      expect(await box.pendingCount(accountId: 'kg:u1'), 0,
          reason: '两条都未真正生效，抵消后应清空，避免云端先加后删');
    });

    test('账号隔离：A 的队列 B 看不到也取不到', () async {
      final box = CloudOutbox.instance;
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
      expect(await box.pendingCount(accountId: 'kg:u2'), 0);
      expect(await box.due(accountId: 'kg:u2'), isEmpty);
    });

    test('成功即出队', () async {
      final box = CloudOutbox.instance;
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
      final due = await box.due(accountId: 'kg:u1');
      await box.markSuccess(due.single.id);
      expect(await box.pendingCount(accountId: 'kg:u1'), 0);
    });

    test('失败按退避排下次，第 6 次转永久失败', () async {
      final box = CloudOutbox.instance;
      final t0 = DateTime(2026, 1, 1, 12);
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack,
          listId: '2', songId: 's1', now: t0);
      var now = t0;
      for (var i = 1; i <= 5; i++) {
        final due = await box.due(accountId: 'kg:u1', now: now);
        expect(due, isNotEmpty, reason: '第 \$i 次尝试应到点');
        await box.markFailure(due.single.id, httpStatus: 500, now: now);
        now = now.add(const Duration(hours: 1)); // 跳过退避等待
      }
      // 第 6 次
      final due = await box.due(accountId: 'kg:u1', now: now);
      expect(due, isNotEmpty);
      await box.markFailure(due.single.id, httpStatus: 500, now: now);
      expect(await box.pendingCount(accountId: 'kg:u1'), 0);
      expect(await box.failedCount(accountId: 'kg:u1'), 1);
    });

    test('403 直接永久失败（不进重试）', () async {
      final box = CloudOutbox.instance;
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
      final due = await box.due(accountId: 'kg:u1');
      await box.markFailure(due.single.id, httpStatus: 403);
      expect(await box.failedCount(accountId: 'kg:u1'), 1);
    });

    test('AUTH 暂停整个队列（due 返回空）', () async {
      final box = CloudOutbox.instance;
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
      final due = await box.due(accountId: 'kg:u1');
      await box.markFailure(due.single.id, failKind: 'AUTH');
      expect(box.paused, isTrue);
      expect(await box.due(accountId: 'kg:u1'), isEmpty);
    });

    test('手动重试把永久失败重置为待处理并解除暂停', () async {
      final box = CloudOutbox.instance;
      await box.enqueue(accountId: 'kg:u1', kind: CloudOpKind.addTrack, listId: '2', songId: 's1');
      final due = await box.due(accountId: 'kg:u1');
      await box.markFailure(due.single.id, failKind: 'AUTH');
      final n = await box.retryAllFailed(accountId: 'kg:u1');
      expect(n, 1);
      expect(box.paused, isFalse);
      expect(await box.pendingCount(accountId: 'kg:u1'), 1);
    });
  });
}