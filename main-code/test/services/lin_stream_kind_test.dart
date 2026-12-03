// [Luolin] T-057 流类型判定单测。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/lin_stream_kind.dart';

void main() {
  test('Content-Type 优先：mpegurl 判为 HLS', () {
    expect(LinStreamKindDetector.detect(
      url: 'https://cdn/x.mp3',
      contentType: 'application/vnd.apple.mpegurl',
    ), LinStreamKind.hls);
    expect(LinStreamKindDetector.detect(
      url: 'https://cdn/x', contentType: 'application/x-mpegURL'),
      LinStreamKind.hls);
    expect(LinStreamKindDetector.detect(
      url: 'https://cdn/x', contentType: 'application/dash+xml'),
      LinStreamKind.hls);
  });

  test('URL 后缀判定：.m3u8 / .m3u / .mpd', () {
    expect(LinStreamKindDetector.detect(url: 'https://cdn/a.m3u8'),
        LinStreamKind.hls);
    expect(LinStreamKindDetector.detect(url: 'https://cdn/a.mpd'),
        LinStreamKind.hls);
    expect(LinStreamKindDetector.detect(url: 'https://cdn/a.M3U8'),
        LinStreamKind.hls);
  });

  test('query 不能骗过后缀判定', () {
    expect(
      LinStreamKindDetector.detect(url: 'https://cdn/a.m3u8?token=abc&t=1'),
      LinStreamKind.hls,
    );
    expect(
      LinStreamKindDetector.detect(url: 'https://cdn/a.mp3?f=.m3u8'),
      LinStreamKind.file,
      reason: 'query 里出现 m3u8 不代表是流',
    );
  });

  test('普通音频/未知一律按单文件（fail-open）', () {
    expect(LinStreamKindDetector.detect(url: 'https://cdn/a.mp3'),
        LinStreamKind.file);
    expect(LinStreamKindDetector.detect(url: 'https://cdn/a.flac'),
        LinStreamKind.file);
    expect(LinStreamKindDetector.detect(url: null, contentType: null),
        LinStreamKind.file);
    expect(LinStreamKindDetector.detect(url: ''), LinStreamKind.file);
  });

  test('HLS 不可下载、不支持精确 seek', () {
    expect(LinStreamKindDetector.isDownloadable(LinStreamKind.hls), isFalse);
    expect(LinStreamKindDetector.isDownloadable(LinStreamKind.file), isTrue);
    expect(LinStreamKindDetector.supportsPreciseSeek(LinStreamKind.hls), isFalse);
    expect(LinStreamKindDetector.supportsPreciseSeek(LinStreamKind.file), isTrue);
  });
}