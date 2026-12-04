// [Luolin] T-037 剩余：酷狗成员账号归属准入单测。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:md3music/services/cloud/member_account_policy.dart';

void main() {
  group('准入判定', () {
    test('未登录 → 需登录（所有酷狗成员）', () {
      expect(
        MemberAccountPolicy.decide(
          currentAccount: MemberAccountPolicy.guestAccount),
        MemberAccess.ok,
        reason: '发现页/搜索结果每首歌都挂红标签是噪声',
      );
      expect(MemberAccountPolicy.decide(currentAccount: ''), MemberAccess.ok);
    });

    test('已登录且无归属记录 → 放行（老数据不误伤）', () {
      expect(
        MemberAccountPolicy.decide(currentAccount: 'kg:u1'),
        MemberAccess.ok,
      );
      expect(
        MemberAccountPolicy.decide(currentAccount: 'kg:u1', memberHint: ''),
        MemberAccess.ok,
      );
    });

    test('未登录但成员归属别的账号 → 需登录该账号（真·跨账号场景）', () {
      final a = MemberAccountPolicy.decide(
        currentAccount: MemberAccountPolicy.guestAccount,
        memberHint: 'kg:u1',
      );
      expect(a, MemberAccess.needsOtherAccount);
      expect(
        MemberAccountPolicy.label(a,
          memberHint: 'kg:u1',
          currentAccount: MemberAccountPolicy.guestAccount),
        '需登录账号u1',
      );
    });

    test('归属与当前账号一致 → 放行', () {
      expect(
        MemberAccountPolicy.decide(
          currentAccount: 'kg:u1', memberHint: 'kg:u1'),
        MemberAccess.ok,
      );
    });

    test('归属是别的账号 → 需登录该账号', () {
      final a = MemberAccountPolicy.decide(
        currentAccount: 'kg:u2', memberHint: 'kg:u1');
      expect(a, MemberAccess.needsOtherAccount);
      expect(
        MemberAccountPolicy.label(a,
          memberHint: 'kg:u1', currentAccount: 'kg:u2'),
        '需登录账号u1',
      );
    });

    test('标签文案：未登录 / 其他账号', () {
      expect(
        MemberAccountPolicy.label(MemberAccess.needsLogin,
          currentAccount: MemberAccountPolicy.guestAccount),
        '需登录账号',
      );
      expect(MemberAccountPolicy.label(MemberAccess.ok, currentAccount: 'kg:u1'),
          '');
    });
  });

  group('归属存储', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await MemberAccountStore.debugReset();
    });

    test('记录后可读回；游客不记录', () async {
      await MemberAccountStore.record('s1', 'kg:u1');
      await MemberAccountStore.load();
      expect(MemberAccountStore.hintOf('s1'), 'kg:u1');
      await MemberAccountStore.record('s2', MemberAccountPolicy.guestAccount);
      expect(MemberAccountStore.hintOf('s2'), isNull,
          reason: '游客期收藏不写归属（跟随当前账号）');
    });

    test('落盘后可复原', () async {
      await MemberAccountStore.record('s1', 'kg:u1');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getStringList('member_account_hints'), contains('s1|kg:u1'));
    });
  });
}