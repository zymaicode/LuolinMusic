// Ground truth dump — 逐字复制自 song_match_provider.dart 的纯函数
final RegExp _noiseChar = RegExp(r'[\s\p{P}\p{S}]', unicode: true);
String normalizeForMatch(String raw) {
  final buffer = StringBuffer();
  for (final rune in raw.toLowerCase().runes) {
    final ch = String.fromCharCode(rune);
    if (_noiseChar.hasMatch(ch)) continue;
    buffer.write(ch);
  }
  return buffer.toString();
}
double bigramSimilarity(String a, String b) {
  if (a.isEmpty || b.isEmpty) return 0;
  if (a == b) return 1;
  if (a.length < 2 || b.length < 2) return a == b ? 1 : 0;
  final grams = <String, int>{};
  for (var i = 0; i < a.length - 1; i++) {
    final g = a.substring(i, i + 2);
    grams[g] = (grams[g] ?? 0) + 1;
  }
  var hits = 0;
  for (var i = 0; i < b.length - 1; i++) {
    final g = b.substring(i, i + 2);
    final count = grams[g];
    if (count != null && count > 0) { hits++; grams[g] = count - 1; }
  }
  return 2 * hits / (a.length - 1 + b.length - 1);
}
void main(){
  for (final s in ['晴天','晴天 (Live)','Qing Tian!','Hello World','周杰伦 - 晴天','M3（自由才是我的人生主旋律）','为时已晚（越大越觉孤单）','🎵Music🎵','  A  B  ','İstanbul','straße'])
    print('N|' + s.codeUnits.join(',') + '|' + normalizeForMatch(s));
  final sims=[['晴天','晴天'],['晴天','晴天live'],['abc','abd'],['音乐','乐器'],['a','b'],['','x'],['hello world','helloWorld']];
  for(final p in sims) print('S|${p[0]}|${p[1]}|' + bigramSimilarity(p[0],p[1]).toString());
}