import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:md3music/core/services/windows_default_font.dart';
import 'package:md3music/providers/theme_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Windows 内置 OTF 可注册为默认全局字体', () async {
    if (!Platform.isWindows) return;
    // ThemeProvider() 构造里会异步读 SharedPreferences（_loadWindowsSettings 链路），
    // 不设 mock 初值就会抛 MissingPluginException 进异步 zone：用例结束得早就静默
    // 吞掉（表现为 +1 之后转 -1、无任何错误文本），结束得晚就在用例内炸开。
    SharedPreferences.setMockInitialValues({});
    final source = File('windows/runner/fonts/SOURCEHANSANSCN-MEDIUM.OTF');
    expect(source.existsSync(), isTrue);
    await WindowsDefaultFont.load(fontFilePath: source.absolute.path);
    expect(WindowsDefaultFont.loadedFamily, WindowsDefaultFont.family);
    expect(ThemeProvider().effectiveFontFamily, WindowsDefaultFont.family);
    // 留一点真实时间：让字体注册与 Provider 的异步链在本用例的 error zone 内收尾，
    // 而不是漏到 teardown（那一漏就没有任何错误文本）。
    await Future<void>.delayed(const Duration(milliseconds: 300));
  });
}
