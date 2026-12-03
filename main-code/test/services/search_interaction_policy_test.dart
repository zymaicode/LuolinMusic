// [Luolin] T-056 搜索交互策略单测。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/data/models/song.dart';
import 'package:md3music/services/lin/search_interaction_policy.dart';

Song _s(String id, {String? tag}) => Song(
  id: id, title: id, artist: 'a', album: 'b',
  duration: const Duration(seconds: 1), sourceTag: tag, isOnline: true,
);

void main() {
  test('防抖 300ms（TRD §29）', () {
    expect(SearchInteractionPolicy.debounce, const Duration(milliseconds: 300));
  });

  test('源内按 id 去重，保留首次出现顺序', () {
    final out = SearchInteractionPolicy.dedupeWithinSource(<Song>[
      _s('a', tag: 'lin:kg:kg'),
      _s('b', tag: 'lin:kw:kw'),
      _s('a', tag: 'lin:kg:kg'),
    ]);
    expect(out.map((e) => e.id), ['a', 'b']);
  });

  test('跨源不合并：同 id 不同源视为两条（R35）', () {
    final out = SearchInteractionPolicy.dedupeWithinSource(<Song>[
      _s('same', tag: 'lin:kg:kg'),
      _s('same', tag: 'lin:kw:kw'),
      _s('same'), // 酷狗条目
    ]);
    expect(out.length, 3, reason: '同名不同源必须各显示一条，不能去重');
  });

  test('着色预算只覆盖前 N 条', () {
    expect(SearchInteractionPolicy.prescreenIndexes(100).length,
        SearchInteractionPolicy.prescreenBudget);
    expect(SearchInteractionPolicy.prescreenIndexes(3), [0, 1, 2]);
    expect(SearchInteractionPolicy.prescreenIndexes(0), isEmpty);
  });

  test('全源搜索每会话限 1 次', () {
    final q = FullSearchQuota();
    expect(q.available, isTrue);
    expect(q.consume(), isTrue);
    expect(q.available, isFalse);
    expect(q.consume(), isFalse, reason: '用完不能再消费');
    q.reset();
    expect(q.available, isTrue, reason: '新会话恢复');
  });
}