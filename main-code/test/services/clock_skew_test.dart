// [Luolin] T-047 时钟偏差校正单测。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/clock_skew_service.dart';

void main() {
  setUp(() => ClockSkewService.instance.debugReset());

  test('按 HTTP-date 校正：服务端比本地快 5 分钟', () {
    final local = DateTime.utc(2026, 12, 3, 8, 0, 0);
    final server = local.add(const Duration(minutes: 5));
    final header = _httpDate(server);
    final ok = ClockSkewService.instance.calibrateFromDateHeader(header, localNow: local);
    expect(ok, isTrue);
    expect(ClockSkewService.instance.skew.inMinutes, 5);
    expect(ClockSkewService.instance.calibrated, isTrue);
  });

  test('服务端比本地慢也校正（负偏差）', () {
    final local = DateTime.utc(2026, 12, 3, 8, 0, 0);
    final server = local.subtract(const Duration(minutes: 3));
    expect(ClockSkewService.instance.calibrateFromDateHeader(_httpDate(server), localNow: local), isTrue);
    expect(ClockSkewService.instance.skew.inMinutes, -3);
  });

  test('偏差超过 24h 不采纳（防止错误响应头毒化时钟）', () {
    final local = DateTime.utc(2026, 12, 3, 8);
    final server = local.add(const Duration(days: 3));
    expect(ClockSkewService.instance.calibrateFromDateHeader(_httpDate(server), localNow: local), isFalse);
    expect(ClockSkewService.instance.skew, Duration.zero);
    expect(ClockSkewService.instance.calibrated, isFalse);
  });

  test('响应头名字大小写不敏感', () {
    final local = DateTime.utc(2026, 12, 3, 8);
    final server = local.add(const Duration(seconds: 90));
    final ok = ClockSkewService.instance.calibrateFromHeaders(
        <String, String>{'DATE': _httpDate(server)}, localNow: local);
    expect(ok, isTrue);
    expect(ClockSkewService.instance.skew.inSeconds, 90);
  });

  test('无 Date 头 / 非法值不影响现有偏移', () {
    expect(ClockSkewService.instance.calibrateFromDateHeader(null), isFalse);
    expect(ClockSkewService.instance.calibrateFromDateHeader(''), isFalse);
    expect(ClockSkewService.instance.calibrateFromDateHeader('not a date'), isFalse);
    expect(ClockSkewService.instance.skew, Duration.zero);
  });

  test('now() 反映偏移', () {
    final local = DateTime.now();
    final server = local.add(const Duration(seconds: 120));
    ClockSkewService.instance.calibrateFromDateHeader(_httpDate(server.toUtc()), localNow: local);
    final diff = ClockSkewService.instance.now().difference(DateTime.now());
    expect(diff.inSeconds, closeTo(120, 5));
  });
}

/// 生成 RFC 1123 形式的 HTTP-date（GMT）。
String _httpDate(DateTime utc) {
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = utc.toUtc();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${days[d.weekday - 1]}, ${two(d.day)} ${months[d.month - 1]} ${d.year} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)} GMT';
}