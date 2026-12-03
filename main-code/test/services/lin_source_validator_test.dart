// [Luolin] T-045 导入源校验单测（对齐 TRD §22.3/§22.4 与上游 utils.ts 规则）。
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/services/lin/lin_source_validator.dart';

const _valid = '''/*
 * @name 测试源
 * @description 只用于测试
 * @version 1.0.0
 * @author 测试者
 * @homepage https://example.com
 */
globalThis.lx.on('request', async () => {});
''';

void main() {
  group('结构校验', () {
    test('合法脚本通过并解析出字段', () {
      final v = LinSourceValidator.validate(_valid);
      expect(v.ok, isTrue, reason: v.errors.join(';'));
      expect(v.info!.name, '测试源');
      expect(v.info!.version, '1.0.0');
      expect(v.info!.author, '测试者');
      expect(v.info!.homepage, 'https://example.com');
      expect(v.info!.sizeBytes, greaterThan(0));
      expect(v.info!.sha256.length, 64, reason: 'SHA-256 十六进制长度');
    });

    test('空内容被拒绝', () {
      final v = LinSourceValidator.validate('   ');
      expect(v.ok, isFalse);
      expect(v.firstError, contains('为空'));
    });

    test('不以块注释开头被拒绝（对齐上游「无效的自定义源文件」）', () {
      final v = LinSourceValidator.validate('function a(){}');
      expect(v.ok, isFalse);
      expect(v.firstError, contains('无效的自定义源文件'));
    });

    test('块注释未闭合被拒绝', () {
      final v = LinSourceValidator.validate('/*\n * @name 无闭合\nfunction a(){}');
      expect(v.ok, isFalse);
      expect(v.firstError, contains('未在 4000 字符内闭合'));
    });

    test('缺少 @name 被拒绝', () {
      final v = LinSourceValidator.validate('/*\n * @version 1.0.0\n */\nvar a=1;');
      expect(v.ok, isFalse);
      expect(v.firstError, contains('@name'));
    });

    test('BOM 前缀不影响校验', () {
      final v = LinSourceValidator.validate('\uFEFF$_valid');
      expect(v.ok, isTrue, reason: v.errors.join(';'));
    });

    test('超长字段按上游上限截断并加省略号', () {
      final longName = 'N' * 40;
      final v = LinSourceValidator.validate('/*\n * @name $longName\n */\nvar a=1;');
      expect(v.ok, isTrue);
      expect(v.info!.name.length, 24);
      expect(v.info!.name.endsWith('...'), isTrue);
    });

    test('超过 4MB 被拒绝', () {
      final big = '/*\n * @name 大文件\n */\n' + ('x' * (4 * 1024 * 1024 + 16));
      final v = LinSourceValidator.validate(big);
      expect(v.ok, isFalse);
      expect(v.firstError, contains('过大'));
    });

    test('同内容哈希稳定，不同内容哈希不同', () {
      final a = LinSourceValidator.validate(_valid).info!.sha256;
      final b = LinSourceValidator.validate(_valid).info!.sha256;
      final c = LinSourceValidator.validate(_valid + '//x').info!.sha256;
      expect(a, b);
      expect(a, isNot(c));
    });
  });

  group('导入链接护栏', () {
    test('公网 HTTPS 通过', () {
      expect(LinSourceValidator.validateImportUrl('https://example.com/a.js'), isNull);
    });
    test('HTTP 被拒绝（仅允许 HTTPS）', () {
      expect(LinSourceValidator.validateImportUrl('http://example.com/a.js'), contains('HTTPS'));
    });
    test('非法链接被拒绝', () {
      expect(LinSourceValidator.validateImportUrl('not a url'), isNotNull);
      expect(LinSourceValidator.validateImportUrl(''), isNotNull);
    });
    test('回环与内网目标被拒绝', () {
      for (final u in const [
        'https://localhost/a.js',
        'https://127.0.0.1/a.js',
        'https://192.168.1.10/a.js',
        'https://10.0.0.5/a.js',
        'https://172.16.3.4/a.js',
        'https://169.254.169.254/latest/meta-data/',
      ]) {
        expect(LinSourceValidator.validateImportUrl(u), isNotNull, reason: u);
      }
    });
  });

  group('私有地址判定', () {
    test('各类私有/回环地址为 true', () {
      for (final h in const [
        'localhost', 'app.local', '127.0.0.1', '10.1.2.3', '192.168.0.1',
        '172.16.0.1', '172.31.255.255', '169.254.169.254', '0.0.0.0', '::1', '',
      ]) {
        expect(LinSourceValidator.isPrivateHost(h), isTrue, reason: h);
      }
    });
    test('公网地址为 false', () {
      for (final h in const ['8.8.8.8', 'example.com', '172.32.0.1', '172.15.0.1', '11.0.0.1']) {
        expect(LinSourceValidator.isPrivateHost(h), isFalse, reason: h);
      }
    });
  });
}