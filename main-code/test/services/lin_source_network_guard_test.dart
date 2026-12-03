// [Luolin] 脚本网络护栏单测（T-045/步4）。
// 重点：宿主自家 Rust 服务在回环段，必须放行——否则 /lin/crypto 被拦，取链全线失败。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/lin_source_validator.dart';

void main() {
  group('公网目标', () {
    test('公网 HTTPS 放行', () {
      expect(LinSourceValidator.networkBlockReason('https://api.example.com/x'), isNull);
    });
    test('公网 HTTP 放行（仅审计，不拦截）', () {
      expect(LinSourceValidator.networkBlockReason('http://songsearch.kugou.com/x'), isNull);
      expect(LinSourceValidator.networkBlockReason('http://search.kuwo.cn/r.s'), isNull);
    });
  });

  group('内网与回环', () {
    test('回环被拦截', () {
      expect(LinSourceValidator.networkBlockReason('http://127.0.0.1:8080/x'), isNotNull);
      expect(LinSourceValidator.networkBlockReason('http://localhost/x'), isNotNull);
    });
    test('私有网段与云元数据被拦截', () {
      for (final u in const [
        'http://192.168.1.2/x', 'http://10.0.0.1/x', 'http://172.20.0.1/x',
        'http://169.254.169.254/latest/meta-data/',
      ]) {
        expect(LinSourceValidator.networkBlockReason(u), isNotNull, reason: u);
      }
    });
    test('非法 URL 被拦截', () {
      expect(LinSourceValidator.networkBlockReason('nonsense'), isNotNull);
      expect(LinSourceValidator.networkBlockReason(''), isNotNull);
    });
  });

  group('宿主服务白名单（关键回归防护）', () {
    test('与宿主基址同 host+port 时放行', () {
      const hostApi = 'http://127.0.0.1:53421';
      expect(
        LinSourceValidator.networkBlockReason('http://127.0.0.1:53421/lin/crypto',
          hostApiBaseUrl: hostApi),
        isNull,
        reason: 'md5/aes/rsa 桥接必须可用，否则签名取链全线失败',
      );
    });
    test('端口不同不放行（避免白名单被放大到任意本机服务）', () {
      const hostApi = 'http://127.0.0.1:53421';
      expect(
        LinSourceValidator.networkBlockReason('http://127.0.0.1:9999/x',
          hostApiBaseUrl: hostApi),
        isNotNull,
      );
    });
    test('宿主基址为空时回环一律拦截', () {
      expect(LinSourceValidator.networkBlockReason('http://127.0.0.1:53421/lin/crypto'),
          isNotNull);
    });
    test('白名单不影响其它内网目标', () {
      const hostApi = 'http://127.0.0.1:53421';
      expect(
        LinSourceValidator.networkBlockReason('http://10.0.0.5/x', hostApiBaseUrl: hostApi),
        isNotNull,
      );
    });
  });
}