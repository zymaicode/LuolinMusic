// [Luolin] T-027 换源位置连续性校准单测。
// 闸门是重点：宁可漏判（不校准）也不能误判（把 seek 抖动写成偏移）。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/lyric_offset_calibration.dart';

void main() {
  test('单个样本不判定', () {
    final c = LyricOffsetCalibration(expectedMs: 10000);
    expect(c.feed(10350), isNull);
    expect(c.done, isFalse);
  });

  test('两个一致样本 → 得出偏移', () {
    final c = LyricOffsetCalibration(expectedMs: 10000);
    expect(c.feed(10350), isNull);
    expect(c.feed(10360), 350);
    expect(c.done, isTrue);
  });

  test('Δ 太小视为噪声（不写偏移）', () {
    final c = LyricOffsetCalibration(expectedMs: 10000);
    c.feed(10050);
    expect(c.feed(10055), isNull);
    expect(c.done, isTrue);
  });

  test('Δ 过大疑似 seek 未生效，放弃', () {
    final c = LyricOffsetCalibration(expectedMs: 10000);
    c.feed(40000);
    expect(c.feed(40005), isNull);
    expect(c.done, isTrue);
  });

  test('样本还在跳就不判定，等稳定后再判', () {
    final c = LyricOffsetCalibration(expectedMs: 10000);
    c.feed(10300);
    expect(c.feed(11000), isNull, reason: '跳变 700ms 不算稳定');
    expect(c.done, isFalse);
    // 后续稳定下来（取最后两个样本）
    c.feed(11400);
    expect(c.feed(11410), 1400);
  });

  test('完成后不再接受样本', () {
    final c = LyricOffsetCalibration(expectedMs: 0);
    c.feed(500);
    expect(c.feed(505), 500, reason: 'Δ 取稳定样本的首个，不是最后一个');
    expect(c.feed(900), isNull);
  });

  test('cancel 后窗口关闭', () {
    final c = LyricOffsetCalibration(expectedMs: 0);
    c.cancel();
    expect(c.done, isTrue);
    expect(c.feed(500), isNull);
  });
}