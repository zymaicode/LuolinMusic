// [Luolin] 步3 导入引导判定单测：确保「什么时候打扰用户」是可验证的产品规则。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/lin_source_guidance.dart';

void main() {
  test('从未探测到数据 → 引导（用户完全无从下手）', () {
    expect(LinSourceGuidance.needed(okCombos: 0, totalCombos: 10, probedEmpty: true), isTrue);
    expect(LinSourceGuidance.reason(okCombos: 0, totalCombos: 10, probedEmpty: true),
        contains('还没有探测到'));
  });

  test('全部失效（0/10）→ 引导', () {
    expect(LinSourceGuidance.needed(okCombos: 0, totalCombos: 10, probedEmpty: false), isTrue);
  });

  test('大面积失效（2/10）→ 引导', () {
    expect(LinSourceGuidance.needed(okCombos: 2, totalCombos: 10, probedEmpty: false), isTrue);
    expect(LinSourceGuidance.reason(okCombos: 2, totalCombos: 10, probedEmpty: false),
        '10 个源×平台里只有 2 个可用');
  });

  test('刚好半数（5/10）→ 不打扰', () {
    expect(LinSourceGuidance.needed(okCombos: 5, totalCombos: 10, probedEmpty: false), isFalse);
  });

  test('多数可用（6/10、8/8）→ 不打扰', () {
    expect(LinSourceGuidance.needed(okCombos: 6, totalCombos: 10, probedEmpty: false), isFalse);
    expect(LinSourceGuidance.needed(okCombos: 8, totalCombos: 8, probedEmpty: false), isFalse);
  });

  test('没有任何源时不叠加引导（走各自空态）', () {
    expect(LinSourceGuidance.needed(okCombos: 0, totalCombos: 0, probedEmpty: true), isFalse);
  });
}