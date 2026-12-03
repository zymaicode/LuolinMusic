// [Luolin] T-057 设备解码能力守卫单测。
// 关键：三态语义不得塌陷——unknown 必须按 fail-open 处理，不能当成不支持。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/core/services/audio_decoder_capabilities.dart';
import 'package:md3music/services/lin/lin_format_guard.dart';

AudioDecoderCapabilitySnapshot _snap({
  Map<DecoderBitDepth, DecoderBitDepthSupport>? flacDepths,
}) {
  return AudioDecoderCapabilitySnapshot(
    deviceKey: 'test|device|fixture|android-34',
    probedAt: DateTime(2026, 1, 1),
    sdkInt: 34,
    entries: <AudioDecoderCapability>[
      AudioDecoderCapability(
        codecName: 'c2.test.flac.decoder',
        mime: 'audio/flac',
        formatLabel: 'FLAC',
        hardware: true,
        softwareOnly: false,
        sampleRates: const <int>[44100, 48000, 96000],
        maxChannels: 2,
        bitDepths: flacDepths ??
            <DecoderBitDepth, DecoderBitDepthSupport>{
              DecoderBitDepth.bit16: DecoderBitDepthSupport.supported,
              DecoderBitDepth.bit24: DecoderBitDepthSupport.unsupported,
            },
        bitDepthProbed: true,
      ),
    ],
  );
}

void main() {
  tearDown(() => LinFormatGuard.debugSetSnapshot(null));

  test('压缩格式无需检查（全设备支持）', () {
    expect(LinFormatGuard.requiredFormat('128k'), isNull);
    expect(LinFormatGuard.requiredFormat('320k'), isNull);
    expect(LinFormatGuard.canDecode('128k'), isTrue);
    expect(LinFormatGuard.canDecode('320k'), isTrue);
  });

  test('无损格式映射到 FLAC 与位深', () {
    expect(LinFormatGuard.requiredFormat('flac'), 'FLAC');
    expect(LinFormatGuard.requiredFormat('flac24bit'), 'FLAC');
    expect(LinFormatGuard.requiredBitDepth('flac'), DecoderBitDepth.bit16);
    expect(LinFormatGuard.requiredBitDepth('flac24bit'), DecoderBitDepth.bit24);
  });

  test('无快照时按未知放行（fail-open，不因探测缺失就全过滤）', () {
    LinFormatGuard.debugSetSnapshot(null);
    expect(LinFormatGuard.canDecode('flac24bit'), isNull);
    expect(LinFormatGuard.downgrade('flac24bit'), 'flac24bit');
  });

  test('快照明确 24bit 不支持 → flac24bit 判不可解', () {
    LinFormatGuard.debugSetSnapshot(_snap());
    expect(LinFormatGuard.canDecode('flac24bit'), isFalse);
    expect(LinFormatGuard.canDecode('flac'), isTrue);
  });

  test('位深未知不塌陷成不支持（TRD 三态约定）', () {
    LinFormatGuard.debugSetSnapshot(_snap(flacDepths: <DecoderBitDepth, DecoderBitDepthSupport>{
      DecoderBitDepth.bit16: DecoderBitDepthSupport.supported,
      DecoderBitDepth.bit24: DecoderBitDepthSupport.unknown,
    }));
    expect(LinFormatGuard.canDecode('flac24bit'), isNull);
    expect(LinFormatGuard.downgrade('flac24bit'), 'flac24bit',
        reason: '未知不该导致降级');
  });

  test('降级链：24bit 不可解 → flac → 320k', () {
    LinFormatGuard.debugSetSnapshot(_snap());
    expect(LinFormatGuard.downgrade('flac24bit'), 'flac');
    LinFormatGuard.debugSetSnapshot(_snap(flacDepths: <DecoderBitDepth, DecoderBitDepthSupport>{
      DecoderBitDepth.bit16: DecoderBitDepthSupport.unsupported,
      DecoderBitDepth.bit24: DecoderBitDepthSupport.unsupported,
    }));
    expect(LinFormatGuard.downgrade('flac24bit'), '320k');
    expect(LinFormatGuard.downgrade('flac'), '320k');
  });

  test('表里没有该格式时按未知放行', () {
    final s = AudioDecoderCapabilitySnapshot(
      deviceKey: 'k', probedAt: DateTime(2026), sdkInt: 34,
      entries: <AudioDecoderCapability>[
        AudioDecoderCapability(
          codecName: 'c2.mp3', mime: 'audio/mpeg', formatLabel: 'MP3',
          hardware: true, softwareOnly: false, sampleRates: const <int>[44100],
          bitDepths: const <DecoderBitDepth, DecoderBitDepthSupport>{},
        ),
      ],
    );
    LinFormatGuard.debugSetSnapshot(s);
    expect(LinFormatGuard.canDecode('flac24bit'), isNull);
  });
}