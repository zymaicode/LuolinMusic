// [Luolin] T-038 不可用原因与点击引导单测。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/services/lin/luolin_source_service.dart';
import 'package:md3music/services/lin/unplayable_reason.dart';

void main() {
  group('原因归一', () {
    test('失败码映射到 6 类原因', () {
      expect(UnplayableReason.fromFailKind(LinFailKind.net), UnplayableReason.networkError);
      expect(UnplayableReason.fromFailKind(LinFailKind.rate), UnplayableReason.networkError);
      expect(UnplayableReason.fromFailKind(LinFailKind.srv), UnplayableReason.allSourcesGone);
      expect(UnplayableReason.fromFailKind(LinFailKind.auth), UnplayableReason.needAccount);
      expect(UnplayableReason.fromFailKind(LinFailKind.right), UnplayableReason.needVip);
      expect(UnplayableReason.fromFailKind(LinFailKind.gone), UnplayableReason.kugouRemoved);
      expect(UnplayableReason.fromFailKind(LinFailKind.none), UnplayableReason.allSourcesGone);
      expect(UnplayableReason.fromFailKind(null), UnplayableReason.unknown);
    });

    test('旧自由文本可兜底推断', () {
      expect(UnplayableReason.fromLegacyText('酷狗已下架'), UnplayableReason.kugouRemoved);
      expect(UnplayableReason.fromLegacyText('已从歌单移除'), UnplayableReason.removedFromPlaylist);
      expect(UnplayableReason.fromLegacyText('该源需更高权益'), UnplayableReason.needVip);
      expect(UnplayableReason.fromLegacyText('需重新登录'), UnplayableReason.needAccount);
      expect(UnplayableReason.fromLegacyText('网络异常'), UnplayableReason.networkError);
      expect(UnplayableReason.fromLegacyText('该源取链失败'), UnplayableReason.allSourcesGone);
      expect(UnplayableReason.fromLegacyText(''), UnplayableReason.unknown);
      expect(UnplayableReason.fromLegacyText('莫名其妙'), UnplayableReason.unknown);
    });

    test('每个原因都有非空中文标签（灰化必须说明为什么）', () {
      for (final r in UnplayableReason.values) {
        expect(r.label.trim(), isNotEmpty, reason: r.name);
      }
    });
  });

  group('点击分级引导', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await TapGuideService.instance.debugReset();
    });

    test('第 1 次静默 / 第 2 次轻提示 / 第 3 次起面板', () async {
      final g = TapGuideService.instance;
      expect(await g.onTap('s1'), TapGuideLevel.silent);
      expect(await g.onTap('s1'), TapGuideLevel.hint);
      expect(await g.onTap('s1'), TapGuideLevel.sheet);
      expect(await g.onTap('s1'), TapGuideLevel.sheet, reason: '第 4 次起仍是面板');
    });

    test('不同歌曲的计数互不影响', () async {
      final g = TapGuideService.instance;
      await g.onTap('s1');
      expect(await g.onTap('s2'), TapGuideLevel.silent);
      expect(g.tapCount('s1'), 1);
      expect(g.tapCount('s2'), 1);
    });

    test('选择「不再提示」后永久静默（原因标签仍由外部展示）', () async {
      final g = TapGuideService.instance;
      await g.decline('s1');
      expect(await g.isDeclined('s1'), isTrue);
      expect(await g.onTap('s1'), TapGuideLevel.silent);
      expect(await g.onTap('s1'), TapGuideLevel.silent);
      expect(g.tapCount('s1'), 0, reason: '静默后不再累计');
    });

    test('负向记忆会落盘（重启后仍静默）', () async {
      await TapGuideService.instance.decline('s1');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('unplayable_declined'), contains('s1'));
    });

    test('空 id 不计数', () async {
      expect(await TapGuideService.instance.onTap(''), TapGuideLevel.silent);
    });

    test('不再提示集合有上限，超出丢最旧的（防无限增长）', () async {
      final g = TapGuideService.instance;
      final n = TapGuideService.maxDeclined + 5;
      for (var i = 0; i < n; i++) {
        await g.decline('s' + i.toString());
      }
      final prefs = await SharedPreferences.getInstance();
      final saved =
          prefs.getStringList('unplayable_declined') ?? const <String>[];
      expect(saved.length, TapGuideService.maxDeclined);
      expect(await g.isDeclined('s0'), isFalse, reason: '最旧的被丢');
      expect(await g.isDeclined('s' + (n - 1).toString()), isTrue,
          reason: '最新的保留');
    });
  });
}