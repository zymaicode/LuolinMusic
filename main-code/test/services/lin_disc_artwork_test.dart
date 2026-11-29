import 'dart:math' as math;
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/modules/player/lin_disc_artwork.dart';

void main() {
  test('20s 整圈 = 2π', () {
    expect(linDiscAngle(kLinDiscPeriodMs), closeTo(2 * math.pi, 1e-9));
  });
  test('10s 半圈 = π', () {
    expect(linDiscAngle(10000), closeTo(math.pi, 1e-9));
  });
  test('0ms = 0，匀速线性', () {
    expect(linDiscAngle(0), 0);
    expect(linDiscAngle(5000), closeTo(math.pi / 2, 1e-9));
  });
}