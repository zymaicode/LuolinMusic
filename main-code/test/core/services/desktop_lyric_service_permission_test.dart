import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/core/services/desktop_lyric_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('无悬浮窗权限时 enable() 不点亮开关且仍尝试拉起授权页', () async {
    var startCalled = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('com.md3music.md3music/floating_lyric'),
      (call) async {
        if (call.method == 'startFloatingLyric') {
          startCalled++;
          // 模拟权限缺失：原生 MainActivity 跳授权页并返回 false
          return false;
        }
        return null;
      },
    );
    // enable() 在权限缺失时会调 showToast -> Fluttertoast.showToast，那里是
    // fire-and-forget 的通道调用；测试环境没有 fluttertoast 插件，异常会丢进
    // 异步 zone：用例结束得早就被吞掉（表现为 +1 转 -1、无任何错误文本），
    // 结束得晚就在用例内炸开。所以这里必须显式 mock，让路径确定可测。
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('PonnamKarthik/fluttertoast'),
      (call) async => true,
    );
    final service = DesktopLyricService.instance;
    // enable() 会按 _tickNeeded() 起周期 ticker；本用例只验权限分支，
    // 不关掉就会留下 pending Timer，收尾阶段报 '+1' 后转 '-1'（无 [E] 行）。
    // 只停定时器，**不撤** mock handler：enable() 内部还有未 await 的通道调用，
    // 收尾时把 handler 撤掉会让它们异步抛 MissingPluginException，而这类错误
    // 在收尾阶段不打任何输出（表现为 +1 之后转 -1、无 [E] 行、无错误文本）。
    addTearDown(service.debugStopAllTimers);
    await service.enable();
    expect(startCalled, 1, reason: '无权限也应调用 startFloatingLyric 触发授权页');
    expect(service.enabled, isFalse);
    // 给在飞的通道调用/授权页拉起留出真实时间（本文件用的是 test()，不是 widget test，
    // 这里的时长是真实时间），确保它们在本用例的 error zone 内结束。
    await Future<void>.delayed(const Duration(milliseconds: 200));
  });
}
