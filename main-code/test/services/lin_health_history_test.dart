import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/luolin_source_service.dart';

void main() {
  test('健康度历史序列：每次记账记录一条，上限12', () {
    final h = LinSourceHealth();
    expect(h.rateHistory.isEmpty, true);
    for (var i = 0; i < 20; i++) { h.recordOk(); }
    expect(h.rateHistory.length, 12, reason: '历史上限12');
    expect(h.rateHistory.every((v) => v == 1.0), true);
  });
  test('成功与失败都写入历史（趋势数据来源）', () {
    final h = LinSourceHealth();
    h.recordOk(); h.recordOk(); h.recordFail();
    expect(h.rateHistory.length, 3);
    expect(h.rateHistory[0], 1.0);
    expect(h.rateHistory[2], closeTo(2/3, 0.001));
  });
}