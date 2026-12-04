// [Luolin] bug 回归：观测性取链调用（搜索着色 / 批量体检）不得记账源健康度。
//
// 真实缺陷：resolve() 内部所有失败分支无条件 recordFail()。搜索页着色每屏探 15 首、
// 体检每轮 100 首，只要某首歌在该源取不到链，就把该源 continuousFails 推高 ——
// 连续 3 次即熔断 10 分钟。结果是「用户只是搜了个歌，好源却被打成不可用」。
//
// 用 LinDebugOverrides 注入故障，可在无 WebView 的情况下走到 resolve 的失败分支。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/services/lin/lin_debug_overrides.dart';
import 'package:md3music/services/lin/lin_source_blocklist.dart';
import 'package:md3music/services/lin/luolin_source_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LinSourceBlocklist.instance.debugReset();
    await LinDebugOverrides.debugReset();
    await LinDebugOverrides.setEnabled(true);
    LuolinSourceService.instance.debugRegisterCaps('t1', <String, dynamic>{
      'kg': <String, dynamic>{
        'actions': <String>['musicUrl'],
        'qualitys': <String>['128k'],
      },
    });
  });

  tearDown(() async {
    await LinDebugOverrides.debugReset();
  });

  test('默认（真实播放）：失败计入健康度', () async {
    await LinDebugOverrides.setFault('t1', 'net');
    final before = LuolinSourceService.instance.healthOf('t1', 'kg').totalFail;
    await LuolinSourceService.instance.resolve(
      platform: 'kg',
      musicInfo: <String, dynamic>{'hash': 'h1'},
      quality: '128k',
      songId: 'song1',
    );
    final after = LuolinSourceService.instance.healthOf('t1', 'kg').totalFail;
    expect(after, before + 1, reason: '播放路径失败应当记账');
  });

  test('观测性调用：失败不记账、不写负反馈', () async {
    await LinDebugOverrides.setFault('t1', 'net');
    final before = LuolinSourceService.instance.healthOf('t1', 'kg').totalFail;
    final blocksBefore =
        (await LinSourceBlocklist.instance.blockedScripts('song1')).length;
    // 连续跑 3 次模拟「搜索着色/体检」批量观测
    for (var i = 0; i < 3; i++) {
      await LuolinSourceService.instance.resolve(
        platform: 'kg',
        musicInfo: <String, dynamic>{'hash': 'h1'},
        quality: '128k',
        songId: 'song1',
        chargeFailure: false,
        chargeNegativeFeedback: false,
      );
    }
    final after = LuolinSourceService.instance.healthOf('t1', 'kg').totalFail;
    expect(after, before, reason: '观测性失败不得推高失败数（否则会熔断好源）');
    expect(LuolinSourceService.instance.healthOf('t1', 'kg').isOpen, isFalse,
        reason: '不得因观测把源熔断');
    expect(
      (await LinSourceBlocklist.instance.blockedScripts('song1')).length,
      blocksBefore,
      reason: '观测性失败不得写歌曲×源负反馈',
    );
  });
}