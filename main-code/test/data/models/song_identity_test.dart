import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/data/models/song.dart';

Song mk(String id, String? tag) => Song(id: id, title: '晴天', artist: '周杰伦',
  album: '叶惠美', duration: const Duration(seconds: 269), sourceTag: tag);

void main() {
  test('同id同来源=同一条', () {
    expect(mk('abc', 'lin:kg:kg').isSameIdentity(mk('abc', 'lin:kg:kg')), true);
  });
  test('同id不同来源=不同条（双源同曲bug回归）', () {
    // 酷狗 href 与洛林 href 都是 'abc'，但分属两源，UI 应只有一条显示播放中。
    expect(mk('abc', null).isSameIdentity(mk('abc', 'lin:kg:kg')), false);
  });
  test('不同id同来源=不同条', () {
    expect(mk('abc', 'lin:kg:kg').isSameIdentity(mk('def', 'lin:kg:kg')), false);
  });
}