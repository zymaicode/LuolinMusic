// [Luolin] T-025 体检扫描器（纯逻辑部分）单测。
// scan() 会走真实取链，单测只覆盖可确定的部分：目标筛选与报告语义。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/data/models/song.dart';
import 'package:md3music/services/lin/lin_playlist_health_scanner.dart';
import 'package:md3music/services/lin/unplayable_reason.dart';

Song _s(String id, {String? tag, Map<String, dynamic>? info}) => Song(
  id: id, title: id, artist: 'a', album: 'b',
  duration: const Duration(seconds: 1),
  sourceTag: tag, linMusicInfo: info, isOnline: tag != null,
);

void main() {
  test('只挑洛林成员且需有定位信息', () {
    final songs = <Song>[
      _s('lin1', tag: 'lin:kg:kg', info: {'hash': 'x'}),
      _s('kugou1'),                       // 酷狗条目：不体检
      _s('linNoInfo', tag: 'lin:kw:kw'),  // 洛林但缺定位信息：跳过
      _s('lin2', tag: 'lin:tx:tx', info: {'songmid': 'y'}),
    ];
    final picked = LinPlaylistHealthScanner.eligible(songs);
    expect(picked.map((e) => e.id), ['lin1', 'lin2']);
  });

  test('单轮上限存在，避免一键扫爆配额', () {
    expect(LinPlaylistHealthScanner.maxPerRun, lessThanOrEqualTo(200));
    expect(LinPlaylistHealthScanner.maxPerRun, greaterThan(0));
  });

  test('报告语义：全通过 / 有失败', () {
    final ok = LinScanReport(hits: const [], scanned: 0, skipped: 0, stopped: false);
    expect(ok.allOk, isTrue);
    expect(ok.failures, isEmpty);

    final hit = LinScanHit(song: _s('a'), ok: false,
        reason: UnplayableReason.allSourcesGone, detail: 'x');
    final bad = LinScanReport(hits: [hit], scanned: 1, skipped: 0, stopped: false);
    expect(bad.allOk, isFalse);
    expect(bad.failures.length, 1);
    expect(bad.failures.first.reason, UnplayableReason.allSourcesGone);
  });
}