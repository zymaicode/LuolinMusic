// [Luolin] T-048 恢复队列重验逻辑单测。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/data/models/song.dart';
import 'package:md3music/services/lin/restored_queue_verifier.dart';

Song _song(String id, {String? localPath, String? sourceTag, bool online = false, Map<String, dynamic>? linInfo})
  => Song(
    id: id, title: id, artist: 'a', album: 'b',
    duration: const Duration(seconds: 100),
    localPath: localPath, sourceTag: sourceTag, isOnline: online,
    linMusicInfo: linInfo,
  );

void main() {
  test('sourceTag 解析平台', () {
    expect(RestoredQueueVerifier.platformOfSourceTag('lin:kg:kg'), 'kg');
    expect(RestoredQueueVerifier.platformOfSourceTag('lin:tx:tx'), 'tx');
    expect(RestoredQueueVerifier.platformOfSourceTag('lin'), isNull);
    expect(RestoredQueueVerifier.platformOfSourceTag('kugou'), isNull);
    expect(RestoredQueueVerifier.platformOfSourceTag(null), isNull);
    expect(RestoredQueueVerifier.platformOfSourceTag(''), isNull);
  });

  test('分类：本地文件优先于在线', () {
    expect(RestoredQueueVerifier.classify(_song('l', localPath: '/x/a.mp3')),
        QueueEntryKind.localFile);
    expect(
      RestoredQueueVerifier.classify(_song('l2', localPath: '/x/a.mp3', sourceTag: 'lin:kg:kg', online: true)),
      QueueEntryKind.localFile,
      reason: '本地文件最可靠，应优先验',
    );
    expect(RestoredQueueVerifier.classify(_song('lin', sourceTag: 'lin:kg:kg')),
        QueueEntryKind.linOnline);
    expect(RestoredQueueVerifier.classify(_song('kg', online: true)),
        QueueEntryKind.kugouOnline);
    expect(RestoredQueueVerifier.classify(_song('other')), QueueEntryKind.other);
    // sourceTag 格式不对 → other（不猜平台，避免跨源借用 R-2）
    expect(RestoredQueueVerifier.classify(_song('bad', sourceTag: 'weird')),
        QueueEntryKind.other);
  });

  test('优先级：本地文件 > 洛林在线 > 酷狗在线 > 其它', () {
    expect(RestoredQueueVerifier.priority(_song('a', localPath: '/a')), 0);
    expect(RestoredQueueVerifier.priority(_song('b', sourceTag: 'lin:kg:kg')), 1);
    expect(RestoredQueueVerifier.priority(_song('c', online: true)), 2);
    expect(RestoredQueueVerifier.priority(_song('d')), 3);
  });

  test('pickForVerification 按优先级排序并裁剪到上限', () {
    final queue = <Song>[
      _song('kugou1', online: true),
      _song('local1', localPath: '/a'),
      _song('lin1', sourceTag: 'lin:kg:kg'),
      _song('other1'),
    ];
    final picked = RestoredQueueVerifier.pickForVerification(queue);
    expect(picked.map((s) => s.id).toList(),
        ['local1', 'lin1', 'kugou1', 'other1']);
  });

  test('超长队列只取上限条数', () {
    final queue = List<Song>.generate(100, (i) => _song('s$i', localPath: '/a$i'));
    final picked = RestoredQueueVerifier.pickForVerification(queue);
    expect(picked.length, RestoredQueueVerifier.maxVerifyCount);
  });
}