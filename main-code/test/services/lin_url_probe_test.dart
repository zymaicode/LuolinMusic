import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/lin_url_probe.dart';

void main() {
  test('206 + audio/mpeg → OK', () {
    expect(LinUrlProbe.classify(206, 'audio/mpeg'), LinProbeVerdict.ok);
  });
  test('200 + audio/mp4 → OK', () {
    expect(LinUrlProbe.classify(200, 'AUDIO/MP4'), LinProbeVerdict.ok); // 大小写不敏感
  });
  test('200 + application/octet-stream → OK（合法音频流）', () {
    expect(LinUrlProbe.classify(200, 'application/octet-stream'), LinProbeVerdict.ok);
  });
  test('200 + video/mp4 → OK（部分容器）', () {
    expect(LinUrlProbe.classify(200, 'video/mp4'), LinProbeVerdict.ok);
  });
  test('200 + text/html → notAudio（假源/错误页）', () {
    expect(LinUrlProbe.classify(200, 'text/html; charset=utf-8'), LinProbeVerdict.notAudio);
  });
  test('403/404/500 → badStatus', () {
    expect(LinUrlProbe.classify(403, 'audio/mpeg'), LinProbeVerdict.badStatus);
    expect(LinUrlProbe.classify(404, 'audio/mpeg'), LinProbeVerdict.badStatus);
    expect(LinUrlProbe.classify(500, 'audio/mpeg'), LinProbeVerdict.badStatus);
  });
}