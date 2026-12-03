// [Luolin] T-050 分层锁死测试：
// 落雪自定义源合约只有 musicUrl/lyric/pic，**没有 search**（TRD §22.5）。
// 因此 ① 搜索只走 musicSdk bundle（不查 _caps）；② 取链候选只取声明了 musicUrl 的源。
// 本测试锁定 ②，防止将来把「不声明 musicUrl 的源」误放进取链链。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/luolin_source_service.dart';

Map<String, dynamic> caps({required List<String> actions, List<String> qualitys = const ['128k']}) =>
    <String, dynamic>{
      'kg': <String, dynamic>{'actions': actions, 'qualitys': qualitys},
    };

void main() {
  setUp(() => LuolinSourceService.instance.clearAll());
  tearDown(() => LuolinSourceService.instance.clearAll());

  test('只声明 musicUrl 的源进入取链候选（导入源形态）', () {
    final svc = LuolinSourceService.instance;
    svc.debugRegisterCaps('import:abc', caps(actions: const ['musicUrl']));
    expect(svc.candidatesFor('kg', '128k'), contains('import:abc'));
  });

  test('没有 musicUrl 能力的源不会进入取链候选', () {
    final svc = LuolinSourceService.instance;
    svc.debugRegisterCaps('weird', caps(actions: const []));
    expect(svc.candidatesFor('kg', '128k'), isNot(contains('weird')));
  });

  test('未启用的源即使有能力也不参与取链', () {
    final svc = LuolinSourceService.instance;
    svc.debugRegisterCaps('import:off', caps(actions: const ['musicUrl']), enabled: false);
    expect(svc.candidatesFor('kg', '128k'), isEmpty);
  });

  test('hasSourceFor 与 candidatesFor 口径一致', () {
    final svc = LuolinSourceService.instance;
    expect(svc.hasSourceFor('kg'), isFalse);
    svc.debugRegisterCaps('import:x', caps(actions: const ['musicUrl']));
    expect(svc.hasSourceFor('kg'), isTrue);
    expect(svc.candidatesFor('kg', '128k'), contains('import:x'));
  });

  test('声明不支持请求音质的源仍可兜底（避免声明差异导致全军覆没）', () {
    final svc = LuolinSourceService.instance;
    svc.debugRegisterCaps('only-flac', caps(actions: const ['musicUrl'], qualitys: const ['flac']));
    expect(svc.candidatesFor('kg', '128k'), contains('only-flac'));
  });

  test('未声明该平台能力的源不参与该平台取链', () {
    final svc = LuolinSourceService.instance;
    svc.debugRegisterCaps('kg-only', caps(actions: const ['musicUrl']));
    expect(svc.candidatesFor('kg', '128k'), contains('kg-only'));
    expect(svc.candidatesFor('tx', '128k'), isEmpty);
  });
}