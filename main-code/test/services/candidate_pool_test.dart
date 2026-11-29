import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/data/models/song.dart';
import 'package:md3music/data/repositories/candidate_pool.dart';

Song _s(String id, {String title = '晴天', String artist = '周杰伦', int sec = 269, String? tag, String album = '叶惠美'}) =>
  Song(id: id, title: title, artist: artist, album: album,
    duration: Duration(seconds: sec), sourceTag: tag, isOnline: true);

void main() {
  setUp(() => CandidatePool.instance.clear());

  test('TRD7.1评分：完全相同的副本得满分并静默采用', () {
    final base = _s('a', tag: 'lin:kg:kg');
    final v = CandidatePool.instance.add(base, _s('b', tag: 'lin:kw:kw'));
    expect(v, CandidateVerdict.silent);
    expect(CandidatePool.instance.candidatesOf(base).first.score, 100);
  });

  test('时长差>8s 否决入池', () {
    final base = _s('a', tag: 'lin:kg:kg');
    final v = CandidatePool.instance.add(base, _s('b', sec: 200, tag: 'lin:kw:kw'));
    expect(v, CandidateVerdict.reject);
  });

  test('variant不同(Live)绝不混入同Recording(R-2)', () {
    final base = _s('a', tag: 'lin:kg:kg');
    final v = CandidatePool.instance.add(base, _s('b', title: '晴天 (Live)', tag: 'lin:kw:kw'));
    expect(v, CandidateVerdict.reject);
  });

  test('bestOf 返回评分最高的候选', () {
    final base = _s('a', tag: 'lin:kg:kg');
    CandidatePool.instance.add(base, _s('low', artist: '其他歌手', tag: 'lin:kw:kw'));
    CandidatePool.instance.add(base, _s('high', tag: 'lin:tx:tx'));
    expect(CandidatePool.instance.bestOf(base)?.id, 'high');
  });

  test('C方案：跨平台同曲同版本(kg→tx)允许自动切源候选', () {
    // R-2精确化: 跨平台同一首原曲=同实体,允许自动切; Live/翻唱才是换版本
    final kg = _s('kg1', tag: 'lin:kg:kg');
    final tx = _s('tx1', tag: 'lin:tx:tx'); // 同标题/歌手/时长/专辑,不同平台
    expect(CandidatePool.sameRecording(kg, tx), true);
    final v = CandidatePool.instance.add(kg, tx);
    expect(v, CandidateVerdict.silent);
    // bestOf 应能选出跨平台候选(自动切源依赖它)
    expect(CandidatePool.instance.bestOf(kg)?.sourceTag, 'lin:tx:tx');
  });

  test('prune 不误删新鲜候选', () {
    final base = _s('a', tag: 'lin:kg:kg');
    CandidatePool.instance.add(base, _s('b', tag: 'lin:kw:kw'));
    final removed = CandidatePool.instance.prune();
    expect(removed, 0);
    expect(CandidatePool.instance.candidatesOf(base).length, 1);
  });
}