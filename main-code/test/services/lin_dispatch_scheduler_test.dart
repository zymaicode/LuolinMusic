import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/lin_dispatch_scheduler.dart';

DispatchCandidate c({double rate=0.8, int fails=0, DateTime? lastOk, bool open=false, int n=20}) =>
  DispatchCandidate(id:'s', successRate:rate, consecutiveFails:fails, lastOkAt:lastOk, circuitOpen:open, totalAttempts:n);

void main() {
  final now = DateTime(2026, 11, 29, 12);
  test('熔断源分=0', () { expect(LinDispatchScheduler.score(c(open:true), now:now), 0.0); });
  test('健康度高者分更高', () {
    expect(LinDispatchScheduler.score(c(rate:0.9,n:50), now:now) > LinDispatchScheduler.score(c(rate:0.3,n:50), now:now), true);
  });
  test('连续失败降权', () {
    expect(LinDispatchScheduler.score(c(fails:2), now:now) < LinDispatchScheduler.score(c(fails:0), now:now), true);
  });
  test('久未成功降权', () {
    final fresh = c(lastOk: now.subtract(const Duration(minutes: 5)));
    final stale = c(lastOk: now.subtract(const Duration(hours: 48)));
    expect(LinDispatchScheduler.score(stale, now:now) < LinDispatchScheduler.score(fresh, now:now), true);
  });
  test('样本少时贝叶斯平滑(不极端)', () {
    final s = LinDispatchScheduler.score(c(rate:1.0,n:1), now:now);
    expect(s > 0 && s < 100, true);
  });
  test('rank降序+记录决策', () {
    final sch = LinDispatchScheduler.instance..clearHistory();
    final r = sch.rank('kg', [c(rate:0.3,n:50), c(rate:0.9,n:50)]);
    expect(r.length, 2);
    expect(sch.history.length, 1);
    expect(sch.history.first.chosenId, r.first.$1);
  });
}