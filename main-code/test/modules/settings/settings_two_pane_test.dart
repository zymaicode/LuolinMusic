import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:md3music/core/theme/app_dimens.dart';
import 'package:md3music/modules/settings/settings_two_pane.dart';

void main() {
  group('SettingsTwoPaneBody', () {
    testWidgets('左列固定宽度、分隔线 1dp、右列占据剩余宽度', (tester) async {
      tester.view.physicalSize = const Size(1000, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const keyMaster = Key('master');
      const keyDetail = Key('detail');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsTwoPaneBody(
              master: Container(key: keyMaster),
              detail: Container(key: keyDetail),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final masterRect = tester.getRect(find.byKey(keyMaster));
      final detailRect = tester.getRect(find.byKey(keyDetail));
      expect(masterRect.width, AppLayout.twoPaneMasterWidth);
      // 右列起点 = 左列宽 + 1dp 分隔线
      expect(detailRect.left, masterRect.right + 1);
      // 右列宽 = 剩余宽度（699 < 720，未触及最大宽约束）
      expect(detailRect.width, 1000 - AppLayout.twoPaneMasterWidth - 1);
    });

    testWidgets('右列可用宽度超过上限时内容约束到 twoPaneDetailMaxWidth 居中', (tester) async {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const keyDetail = Key('detail');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettingsTwoPaneBody(
              master: const SizedBox(),
              detail: Container(key: keyDetail),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final detailRect = tester.getRect(find.byKey(keyDetail));
      // 契约已变更（2026-11 大屏自适应）：twoPaneDetailMaxWidth 不再是硬上限，
      // 而是大屏扩展的**基准宽度**——右侧可用宽度超过它时按可用宽度的 92% 扩展；
      // 手机/窄面板仍以它为上限（见 AppLayout.contentWidthFor 与 ContentWidth）。
      final available = 1400 - AppLayout.twoPaneMasterWidth - 1;
      final expectedWidth = AppLayout.contentWidthFor(
        available,
        compactWidth: AppLayout.twoPaneDetailMaxWidth,
        adaptive: true,
      );
      expect(detailRect.width, moreOrLessEquals(expectedWidth, epsilon: 0.5));
      expect(detailRect.width, greaterThan(AppLayout.twoPaneDetailMaxWidth),
          reason: '大屏应扩展，而不是被 720 卡死（旧断言即此处过时）');
      // 居中：左右留白均等
      final expectedLeft = (available - expectedWidth) / 2 +
          AppLayout.twoPaneMasterWidth +
          1;
      expect(detailRect.left, moreOrLessEquals(expectedLeft, epsilon: 0.5));
    });
  });
}
