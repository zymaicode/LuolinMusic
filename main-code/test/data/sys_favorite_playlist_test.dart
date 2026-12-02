// [Luolin] T-052「我喜欢」系统歌单（sys:favorite）单测。
// 覆盖：酷狗成员不入本地容器、洛林成员入容器并去重、移出不删其它成员、只读回洛林成员。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/data/models/song.dart';
import 'package:md3music/data/repositories/local_playlist_repository.dart';

Song _lin(String id, {String tag = 'lin:builtin:fish:kg'}) => Song(
      id: id, title: '洛林歌$id', artist: '歌手', album: '专辑',
      duration: const Duration(seconds: 200), sourceTag: tag,
    );

Song _kugou(String id) => Song(
      id: id, title: '酷狗歌$id', artist: '歌手', album: '专辑', duration: const Duration(seconds: 200),
    );

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    LocalPlaylistRepository.instance.invalidateCache();
  });

  test('酷狗成员不进本地 sys:favorite（走云端原生收藏）', () async {
    final repo = LocalPlaylistRepository.instance;
    await repo.addSysFavorite(_kugou('k1'));
    final lin = await repo.sysFavoriteLinSongs();
    expect(lin, isEmpty, reason: '酷狗成员应完全不入本地容器（R-1 语义）');
    final all = await repo.loadAll();
    expect(all.any((p) => p.id == LocalPlaylistRepository.sysFavoriteId), isFalse);
  });

  test('洛林成员自动创建 sys:favorite 并置顶新成员', () async {
    final repo = LocalPlaylistRepository.instance;
    await repo.addSysFavorite(_lin('l1'));
    await repo.addSysFavorite(_lin('l2'));
    final lin = await repo.sysFavoriteLinSongs();
    expect(lin.length, 2);
    expect(lin.first.id, 'l2', reason: '最新收藏置顶');
    final all = await repo.loadAll();
    final fav = all.firstWhere((p) => p.id == LocalPlaylistRepository.sysFavoriteId);
    expect(fav.name, '我喜欢');
    expect(fav.isLocal, isTrue);
  });

  test('同一 id+sourceTag 重复加入不产生重复成员', () async {
    final repo = LocalPlaylistRepository.instance;
    await repo.addSysFavorite(_lin('l1'));
    await repo.addSysFavorite(_lin('l1'));
    expect((await repo.sysFavoriteLinSongs()).length, 1);
  });

  test('同曲不同源可各存一条（R35 两源同级不合并）', () async {
    final repo = LocalPlaylistRepository.instance;
    await repo.addSysFavorite(_lin('same', tag: 'lin:builtin:fish:kg'));
    await repo.addSysFavorite(_lin('same', tag: 'lin:builtin:fish:tx'));
    expect((await repo.sysFavoriteLinSongs()).length, 2);
  });

  test('移出只删该成员，不删其它成员（R-5）', () async {
    final repo = LocalPlaylistRepository.instance;
    await repo.addSysFavorite(_lin('l1'));
    await repo.addSysFavorite(_lin('l2'));
    await repo.removeSysFavorite(_lin('l1'));
    final lin = await repo.sysFavoriteLinSongs();
    expect(lin.length, 1);
    expect(lin.single.id, 'l2');
  });

  test('洛林成员完整快照持久化（含 linMusicInfo），重启可读', () async {
    final repo = LocalPlaylistRepository.instance;
    final song = Song(
      id: 'l9', title: '带元数据', artist: '歌手', album: '专辑', duration: const Duration(seconds: 210),
      sourceTag: 'lin:builtin:fish:kg',
      linMusicInfo: <String, dynamic>{'hash': 'abc123', 'source': 'kg'},
    );
    await repo.addSysFavorite(song);
    repo.invalidateCache(); // 模拟重启：丢弃内存缓存，从 SharedPreferences 重读
    final lin = await repo.sysFavoriteLinSongs();
    expect(lin.single.linMusicInfo?['hash'], 'abc123',
        reason: '洛林成员必须存完整取链元数据，否则源失效后无法再取链');
  });
}