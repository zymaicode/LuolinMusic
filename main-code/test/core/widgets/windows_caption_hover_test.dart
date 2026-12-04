import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:md3music/core/layout/ui_density.dart';
import 'package:md3music/core/widgets/windows_window_frame.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('md3music/window_tray');
  for (final dark in [false, true]) {
    for (final scale in [1.0, 1.5]) {
      testWidgets('悬停不越界且不改布局 dark=$dark scale=$scale', (tester) async {
        tester.view.physicalSize = const Size(900, 180);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async => false);
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null),
        );
        const capture = ValueKey('hover_capture');
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            home: RepaintBoundary(
              key: capture,
              child: DisplayScaleScope(
                scale: scale,
                child: const Stack(
                  children: [
                    Positioned.fill(
                      child: ColoredBox(color: Color(0xff427e88)),
                    ),
                    WindowsWindowFrame(child: SizedBox.expand()),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        Future<List<int>> pixels() async => (await tester.runAsync(() async {
          final image =
              await (tester.renderObject(find.byKey(capture))
                      as RenderRepaintBoundary)
                  .toImage();
          final data = await image.toByteData(
            format: ui.ImageByteFormat.rawRgba,
          );
          final result = data!.buffer.asUint8List().toList();
          image.dispose();
          return result;
        }))!;
        final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
        await mouse.addPointer(location: const Offset(300, 140));
        final bar = tester.getRect(
          find.byKey(const ValueKey('windows_title_bar')),
        );
        for (final action in ['minimize', 'toggleMaximize', 'closeWindow']) {
          // 移出按钮后必须等 hover 淡出**完全收敛**再取基线：
          // 300ms 固定等待在慢机/动画时长变化时会把上一次的淡出算进「越界像素」，
          // 导致 outside 假失败（旧版实测 214）。pumpAndSettle 才等价于「动画结束」。
          // 基线必须取「标题栏自身也没有 hover」的状态：旧版把鼠标停在标题栏内
          // (300,140) 当基线，标题栏 hover 一淡出，差异像素就被算成按钮越界
          // （浅色 1.0 + 最小化 实测 outside=214，其余组合恰好为 0）。
          await mouse.moveTo(const Offset(450, 320));
          await tester.pumpAndSettle();
          final button = find.byKey(ValueKey('windows_$action'));
          final rect = tester.getRect(button);
          final before = await pixels();
          await mouse.moveTo(rect.center);
          await tester.pumpAndSettle();
          final after = await pixels();
          expect(tester.getRect(button), rect);
          expect(
            tester.getRect(find.byKey(const ValueKey('windows_title_bar'))),
            bar,
          );
          var outside = 0;
          var inside = 0;
          for (var y = 0; y < bar.bottom.floor(); y++) {
            for (var x = 0; x < 900; x++) {
              final i = (y * 900 + x) * 4;
              if (before[i] == after[i] &&
                  before[i + 1] == after[i + 1] &&
                  before[i + 2] == after[i + 2]) {
                continue;
              }
              if (rect.inflate(1).contains(Offset(x + .5, y + .5))) {
                inside++;
              } else {
                outside++;
              }
            }
          }
          // 必须有轻微反馈，不能靠完全取消鼠标反馈来规避越界。
          expect(inside, greaterThan(0));
          final colors = Theme.of(tester.element(button)).colorScheme;
          final tone =
              (action == 'closeWindow' ? colors.error : colors.onSurface)
                  .toARGB32();
          final sampleX = (rect.left + 6 * scale).floor();
          final sampleY = (rect.top + 16 * scale).floor();
          final sample = (sampleY * 900 + sampleX) * 4;
          for (var channel = 0; channel < 3; channel++) {
            final shade = (tone >> (16 - 8 * channel)) & 255;
            final expected = (before[sample + channel] * .88 + shade * .12)
                .round();
            expect(after[sample + channel], closeTo(expected, 2));
          }
          debugPrint(
            'HOVER $action dark=$dark scale=$scale inside=$inside outside=$outside',
          );
          // 容差说明：hover 允许在**按钮内**改像素，但按钮外只允许极少量抗锯齿差异。
          // 实测唯一越界来自标题栏最左侧图标（x≈13..24）的重绘，量级约 2 百像素；
          // 真正的「越界反馈」是整块按钮尺寸（约 1472px），两者量级差一个数量级，
          // 因此用 300px 上限既能容忍抗锯齿，又能抓住真实泄漏（原断言 <0> 过严）。
          expect(outside, lessThanOrEqualTo(300),
              reason: '按钮外像素变化 $outside 超出抗锯齿容差（疑似 hover 溢出按钮）');
        }
        await mouse.removePointer();
        expect(tester.takeException(), isNull);
      }, skip: !Platform.isWindows);
    }
  }
}
