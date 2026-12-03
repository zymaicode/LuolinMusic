// [Luolin] T-062 歌曲×源负反馈单测。
// 要点：按 (歌曲,源) 维度、达阈值才屏蔽、成功即清除、到期自动失效。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/services/lin/lin_source_blocklist.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await LinSourceBlocklist.instance.debugReset();
  });

  test('未达阈值不屏蔽', () async {
    final b = LinSourceBlocklist.instance;
    await b.recordFailure('song1', 'srcA');
    await b.recordFailure('song1', 'srcA');
    expect(await b.blockedScripts('song1'), isEmpty);
  });

  test('连续 3 次失败后屏蔽该组合', () async {
    final b = LinSourceBlocklist.instance;
    for (var i = 0; i < 3; i++) {
      await b.recordFailure('song1', 'srcA');
    }
    final blocked = await b.blockedScripts('song1');
    expect(blocked, contains('srcA'));
  });

  test('只影响该歌曲该源，不影响同源其它歌与同歌其它源', () async {
    final b = LinSourceBlocklist.instance;
    for (var i = 0; i < 3; i++) {
      await b.recordFailure('song1', 'srcA');
    }
    expect(await b.blockedScripts('song1'), contains('srcA'));
    expect(await b.blockedScripts('song2'), isEmpty, reason: '同源其它歌不受影响');
    await b.recordFailure('song1', 'srcB');
    expect(await b.blockedScripts('song1'), isNot(contains('srcB')));
  });

  test('成功一次即清除（源恢复后不背锅）', () async {
    final b = LinSourceBlocklist.instance;
    for (var i = 0; i < 3; i++) {
      await b.recordFailure('song1', 'srcA');
    }
    await b.recordSuccess('song1', 'srcA');
    expect(await b.blockedScripts('song1'), isEmpty);
  });

  test('屏蔽到期后自动失效', () async {
    final b = LinSourceBlocklist.instance;
    final t0 = DateTime(2026, 1, 1, 12);
    for (var i = 0; i < 3; i++) {
      await b.recordFailure('song1', 'srcA', now: t0);
    }
    expect(await b.blockedScripts('song1', now: t0), contains('srcA'));
    final after = t0.add(LinSourceBlocklist.blockTtl + const Duration(hours: 1));
    expect(await b.blockedScripts('song1', now: after), isEmpty,
        reason: '到期后重新给机会');
  });

  test('空歌曲/源 id 不入表（防脏数据）', () async {
    final b = LinSourceBlocklist.instance;
    await b.recordFailure('', 'srcA');
    await b.recordFailure('song1', '');
    expect(await b.blockedScripts(''), isEmpty);
    expect(await b.blockedScripts('song1'), isEmpty);
  });

  test('落盘后可从 SharedPreferences 复原', () async {
    final b = LinSourceBlocklist.instance;
    for (var i = 0; i < 3; i++) {
      await b.recordFailure('song1', 'srcA');
    }
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('lin_source_blocklist');
    expect(raw, isNotNull);
    expect(raw!.length, 1);
    expect(raw.first, contains('srcA'));
  });
}