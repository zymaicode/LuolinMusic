// [Luolin] T-059 故障注入单测。
// 关键：默认关闭时注入必须无效（不能因为残留配置影响正常用户）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/services/lin/lin_debug_overrides.dart';
import 'package:md3music/services/lin/luolin_source_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LinDebugOverrides.debugReset();
  });

  test('默认关闭：注入规则不生效', () async {
    await LinDebugOverrides.setFault('srcA', 'net');
    expect(LinDebugOverrides.enabled, isFalse);
    expect(LinDebugOverrides.failKindFor('srcA'), isNull);
    expect(LinDebugOverrides.emptiesFor('srcA'), isFalse);
  });

  test('开启后按规则返回对应失败码', () async {
    await LinDebugOverrides.setEnabled(true);
    await LinDebugOverrides.setFault('srcA', 'rate');
    expect(LinDebugOverrides.failKindFor('srcA'), LinFailKind.rate);
    await LinDebugOverrides.setFault('srcB', 'auth');
    expect(LinDebugOverrides.failKindFor('srcB'), LinFailKind.auth);
    await LinDebugOverrides.setFault('srcC', 'gone');
    expect(LinDebugOverrides.failKindFor('srcC'), LinFailKind.gone);
  });

  test('empty 注入表示「返回空」而非失败码', () async {
    await LinDebugOverrides.setEnabled(true);
    await LinDebugOverrides.setFault('srcA', 'empty');
    expect(LinDebugOverrides.failKindFor('srcA'), isNull);
    expect(LinDebugOverrides.emptiesFor('srcA'), isTrue);
  });

  test('关闭调试模式会清空注入规则', () async {
    await LinDebugOverrides.setEnabled(true);
    await LinDebugOverrides.setFault('srcA', 'net');
    await LinDebugOverrides.setEnabled(false);
    expect(LinDebugOverrides.faults, isEmpty);
    await LinDebugOverrides.setEnabled(true);
    expect(LinDebugOverrides.failKindFor('srcA'), isNull);
  });

  test('clearFaults 只清规则不改开关', () async {
    await LinDebugOverrides.setEnabled(true);
    await LinDebugOverrides.setFault('srcA', 'net');
    await LinDebugOverrides.clearFaults();
    expect(LinDebugOverrides.enabled, isTrue);
    expect(LinDebugOverrides.faults, isEmpty);
  });

  test('未知规则不产生失败码（不误伤）', () async {
    await LinDebugOverrides.setEnabled(true);
    await LinDebugOverrides.setFault('srcA', 'nonsense');
    expect(LinDebugOverrides.failKindFor('srcA'), isNull);
    expect(LinDebugOverrides.emptiesFor('srcA'), isFalse);
  });
}