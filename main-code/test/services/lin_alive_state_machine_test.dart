import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/data/models/song.dart';
import 'package:md3music/data/repositories/candidate_pool.dart';
import 'package:md3music/services/lin/lin_alive_state_machine.dart';

Song _song(String id, {String? tag, Duration? dur}) => Song(
  id: id, title: '晴天', artist: '周杰伦', album: '叶惠美',
  duration: dur ?? const Duration(seconds: 269),
  isOnline: true, sourceTag: tag,
);

void main() {
  setUp(() { CandidatePool.instance.clear(); LinAliveStateMachine.instance.clear(); });

  test('取链成功且候选≥2 → A稳定', () {
    final base = _song('a', tag: 'lin:kg:kg');
    CandidatePool.instance.add(base, _song('c1', tag: 'lin:kw:kw'));
    CandidatePool.instance.add(base, _song('c2', tag: 'lin:tx:tx'));
    final t = LinAliveStateMachine.instance.evaluate(base, resolveOk: true);
    expect(t.to, LinAliveLevel.a);
  });

  test('取链失败但候选池有强候选(≥80) → B需关注', () {
    final base = _song('b', tag: 'lin:kg:kg');
    // 完全相同的标题/歌手/时长/专辑 → 40+25+20+10+5=100 分
    CandidatePool.instance.add(base, _song('s1', tag: 'lin:kw:kw'));
    final t = LinAliveStateMachine.instance.evaluate(base, resolveOk: false);
    expect(t.to, LinAliveLevel.b);
  });

  test('取链失败且无候选 → C已失联，成员不删', () {
    final base = _song('c', tag: 'lin:kg:kg');
    final t = LinAliveStateMachine.instance.evaluate(base, resolveOk: false);
    expect(t.to, LinAliveLevel.c);
    expect(LinAliveStateMachine.instance.levelOf('c'), LinAliveLevel.c);
  });

  test('C级成员10min内不可重复探测', () {
    final base = _song('d', tag: 'lin:kg:kg');
    LinAliveStateMachine.instance.evaluate(base, resolveOk: false); // → C，记探测时间
    expect(LinAliveStateMachine.instance.canProbe('d'), false);
    expect(LinAliveStateMachine.instance.canProbe('unknown'), true);
  });

  test('C失联后重新取链成功可升级（recheck恢复路径）', () {
    final base = _song('r', tag: 'lin:kg:kg');
    final t1 = LinAliveStateMachine.instance.evaluate(base, resolveOk: false);
    expect(t1.to, LinAliveLevel.c);
    final t2 = LinAliveStateMachine.instance.recheck(base, resolveOk: true);
    expect(t2.from, LinAliveLevel.c);
    expect(t2.to, LinAliveLevel.b); // 恢复但候选<2 → B
  });

  test('L3用户绑定直达A稳定', () {
    final base = _song('l3', tag: 'lin:kg:kg');
    LinAliveStateMachine.instance.evaluate(base, resolveOk: false); // 先C
    LinAliveStateMachine.instance.markL3Bound('l3');
    expect(LinAliveStateMachine.instance.levelOf('l3'), LinAliveLevel.a);
  });

  test('不同variant(Live)不混入同Recording候选', () {
    final base = _song('e', tag: 'lin:kg:kg');
    final live = Song(id: 'e_live', title: '晴天 (Live)', artist: '周杰伦', album: '',
      duration: const Duration(seconds: 269), sourceTag: 'lin:kw:kw');
    final v = CandidatePool.instance.add(base, live);
    expect(v, CandidateVerdict.reject);
  });
}