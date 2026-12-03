// [Luolin] T-037 数据归属单测。
// 锁定：老数据=设备资产恒可见、账号资产按账号隔离、adopt 改归属、
// **内部增删改不得丢掉其他账号的歌单**（最危险的回归点）。
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:md3music/data/models/playlist.dart';
import 'package:md3music/data/repositories/local_playlist_repository.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    LocalPlaylistRepository.instance.invalidateCache();
    LocalPlaylistRepository.accountResolver = () => Playlist.guestAccount;
    LocalPlaylistRepository.showOtherAccounts = false;
  });

  test('新建歌单写入当前账号归属', () async {
    LocalPlaylistRepository.accountResolver = () => 'kg:u1';
    final p = await LocalPlaylistRepository.instance.create('账号A歌单');
    expect(p.ownerAccount, 'kg:u1');
  });

  test('账号资产：A 建的在 B 下不可见', () async {
    final repo = LocalPlaylistRepository.instance;
    LocalPlaylistRepository.accountResolver = () => 'kg:u1';
    await repo.create('A的歌单');
    LocalPlaylistRepository.accountResolver = () => 'kg:u2';
    expect(await repo.loadAll(), isEmpty);
  });

  test('设备资产（guest 创建）在任何账号下都可见', () async {
    final repo = LocalPlaylistRepository.instance;
    await repo.create('设备歌单'); // 当前为 guest
    LocalPlaylistRepository.accountResolver = () => 'kg:u1';
    final list = await repo.loadAll();
    expect(list.length, 1);
    expect(list.single.ownerAccount, Playlist.guestAccount);
  });

  test('老数据无 ownerAccount 时按设备资产处理（升级不丢歌单）', () async {
    // 模拟升级前写入的 JSON：没有 ownerAccount 字段
    final legacy = '{"id":"local:1","name":"老歌单","songCount":0,'
        '"songs":[],"isLocal":true,"sort":0}';
    SharedPreferences.setMockInitialValues(<String, Object>{
      'luolin_local_playlists': <String>[legacy],
      'luolin_local_playlists_schema': 1,
    });
    LocalPlaylistRepository.instance.invalidateCache();
    LocalPlaylistRepository.accountResolver = () => 'kg:anyone';
    final list = await LocalPlaylistRepository.instance.loadAll();
    expect(list.length, 1, reason: '升级后老歌单必须仍可见');
    expect(list.single.ownerAccount, Playlist.guestAccount);
  });

  test('showOtherAccounts 开启后可见其他账号歌单（只读场景）', () async {
    final repo = LocalPlaylistRepository.instance;
    LocalPlaylistRepository.accountResolver = () => 'kg:u1';
    await repo.create('A的歌单');
    LocalPlaylistRepository.accountResolver = () => 'kg:u2';
    expect(await repo.loadAll(), isEmpty);
    LocalPlaylistRepository.showOtherAccounts = true;
    expect((await repo.loadAll()).length, 1);
  });

  test('adopt 把归属改为当前账号', () async {
    final repo = LocalPlaylistRepository.instance;
    LocalPlaylistRepository.accountResolver = () => 'kg:u1';
    final p = await repo.create('待接管');
    LocalPlaylistRepository.accountResolver = () => 'kg:u2';
    expect(await repo.adopt(p.id), isTrue);
    final list = await repo.loadAll();
    expect(list.single.ownerAccount, 'kg:u2');
  });

  test('关键回归：在 B 下增删改不能丢掉 A 的歌单', () async {
    final repo = LocalPlaylistRepository.instance;
    LocalPlaylistRepository.accountResolver = () => 'kg:u1';
    final a = await repo.create('A的歌单');
    // 切到 B：A 的歌单对 UI 不可见
    LocalPlaylistRepository.accountResolver = () => 'kg:u2';
    expect(await repo.loadAll(), isEmpty);
    // B 做各种写操作（create/rename/delete 都会重建缓存）
    final b = await repo.create('B的歌单');
    await repo.rename(b.id, 'B改名');
    // 切回 A：A 的歌单必须还在
    LocalPlaylistRepository.accountResolver = () => 'kg:u1';
    final back = await repo.loadAll();
    expect(back.map((e) => e.id), contains(a.id),
        reason: '内部写操作必须基于完整列表，否则会把其他账号的歌单写丢');
    // B 的歌单仍在底层完整列表里（切回 B 可见）
    LocalPlaylistRepository.accountResolver = () => 'kg:u2';
    expect((await repo.loadAll()).map((e) => e.name), contains('B改名'));
  });
}