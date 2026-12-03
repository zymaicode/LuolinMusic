// [Luolin] T-055 导入源注册表单测。
// 覆盖：记录/读取/覆盖/删除、文件导入无来源地址时不可检查更新、坏数据容错。
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/services/lin/lin_source_registry.dart';
import 'package:md3music/services/lin/lin_source_update_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('记录后可按 id 读回，字段完整', () async {
    final rec = LinSourceRecord(
      sourceId: 'import:abcd1234',
      sourceUrl: 'https://example.com/a.js',
      name: '测试源', version: '1.0.0',
      sizeBytes: 1234, sha256: 'f' * 64,
      importedAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    await LinSourceRegistry.record(rec);
    final back = await LinSourceRegistry.get('import:abcd1234');
    expect(back, isNotNull);
    expect(back!.sourceUrl, 'https://example.com/a.js');
    expect(back.name, '测试源');
    expect(back.version, '1.0.0');
    expect(back.sizeBytes, 1234);
    expect(back.canCheckUpdate, isTrue);
    expect(back.importedAt.millisecondsSinceEpoch, 1700000000000);
  });

  test('文件导入（无来源地址）不可检查更新', () async {
    await LinSourceRegistry.record(LinSourceRecord(
      sourceId: 'import:file01', name: '本地源', importedAt: DateTime.now(),
    ));
    final back = await LinSourceRegistry.get('import:file01');
    expect(back!.canCheckUpdate, isFalse);
    // 更新检查应直接给出「无来源地址」的明确错误，而不是去发网络请求
    final r = await LinSourceUpdateService.check(sourceId: 'import:file01');
    expect(r.ok, isFalse);
    expect(r.error, contains('没有来源地址'));
  });

  test('重复记录同 id 覆盖旧值（更新后换哈希）', () async {
    await LinSourceRegistry.record(LinSourceRecord(
      sourceId: 'import:x', version: '1.0.0', sha256: 'a' * 64,
      sizeBytes: 100, importedAt: DateTime.now(),
    ));
    await LinSourceRegistry.record(LinSourceRecord(
      sourceId: 'import:x', version: '2.0.0', sha256: 'b' * 64,
      sizeBytes: 200, importedAt: DateTime.now(),
    ));
    final back = await LinSourceRegistry.get('import:x');
    expect(back!.version, '2.0.0');
    expect(back.sizeBytes, 200);
  });

  test('删除后读不到', () async {
    await LinSourceRegistry.record(LinSourceRecord(
      sourceId: 'import:y', name: 'Y', importedAt: DateTime.now(),
    ));
    await LinSourceRegistry.remove('import:y');
    expect(await LinSourceRegistry.get('import:y'), isNull);
  });

  test('存储内容损坏时降级为空表而不抛异常', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'lin_source_registry': 'not-json-at-all',
    });
    expect(await LinSourceRegistry.loadAll(), isEmpty);
  });

  test('未知 id 的更新检查返回明确错误而非崩溃', () async {
    final r = await LinSourceUpdateService.check(sourceId: 'import:none');
    expect(r.ok, isFalse);
    expect(r.error, isNotEmpty);
  });

  test('注册表以 JSON map 落盘（可被外部审计脚本读取）', () async {
    await LinSourceRegistry.record(LinSourceRecord(
      sourceId: 'import:z', name: 'Z', importedAt: DateTime.now(),
    ));
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('lin_source_registry');
    expect(raw, isNotNull);
    final map = jsonDecode(raw!);
    expect(map, isA<Map>());
    expect((map as Map).containsKey('import:z'), isTrue);
  });
}