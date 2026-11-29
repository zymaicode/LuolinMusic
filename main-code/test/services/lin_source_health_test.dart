import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/luolin_source_service.dart';

void main() {
  test('探活失败记账：失败3次触发熔断（治理生效的前提）', () {
    final h = LinSourceHealth();
    expect(h.isOpen, false);
    h.recordFail(); h.recordFail();
    expect(h.isOpen, false, reason: '2次失败不熔断');
    h.recordFail();
    expect(h.isOpen, true, reason: '3次失败熔断10分钟');
    expect(h.consecutiveFails, 3);
    expect(h.successRate, 0.0);
  });
  test('从未成功→needsRevalidation=true（面板待验证）', () {
    expect(LinSourceHealth().needsRevalidation, true);
  });
  test('探活成功清除失败与熔断（源恢复能反映到面板）', () {
    final h = LinSourceHealth();
    h.recordFail(); h.recordFail(); h.recordFail();
    expect(h.isOpen, true);
    h.recordOk();
    expect(h.isOpen, false, reason: '成功清除熔断');
    expect(h.consecutiveFails, 0);
    expect(h.needsRevalidation, false, reason: '刚成功不再待验证');
    expect(h.successRate, 0.25);
  });
}