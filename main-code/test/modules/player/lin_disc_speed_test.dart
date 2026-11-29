import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/modules/player/lin_disc_artwork.dart';

void main() {
  test('20s/圈：一帧16ms的角度增量正确', () {
    // 16000µs = 16ms；20s/圈 → 每帧 16/20000 圈 = 0.0008圈 = 0.0050265弧度
    final d = linDiscAngleDelta(16000);
    final expected = (16 / 20000) * 2 * math.pi;
    expect(d, closeTo(expected, 1e-10));
  });
  test('累计 20000ms 恰好一圈', () {
    final d = linDiscAngle(20000);
    expect(d, closeTo(2 * math.pi, 1e-10));
  });
  test('60fps 跑 20 秒累计转 1 圈（不快1000倍）', () {
    var total = 0.0;
    // 1250帧×16ms=20s
    for (var i = 0; i < 1250; i++) { total += linDiscAngleDelta(16000); }
    expect(total / (2 * math.pi), closeTo(1.0, 0.02));
  });
}