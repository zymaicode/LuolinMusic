import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:md3music/core/theme/app_theme.dart';
import 'package:md3music/core/widgets/app_background.dart';
import 'package:md3music/providers/theme_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('嵌套路由静止后不重复叠加壁纸', (tester) async {
    SharedPreferences.setMockInitialValues({'use_background_image': true});
    final provider = ThemeProvider(initialUseBackgroundImage: true);
    final innerNavigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          theme: AppTheme.lightThemeFromSeed(AppTheme.defaultSeedColor),
          builder: (context, child) => Stack(
            fit: StackFit.expand,
            children: [const AppBackground(), child!],
          ),
          home: Navigator(
            key: innerNavigator,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (_) => const Center(child: Text('内部页面')),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 现设计：壁纸**只有全局一层**（app.dart 的 MaterialApp.builder），
    // 路由不再各自持有一层，也不再靠 Opacity 淡出。旧断言（3 层 + 2 个 Opacity=0）
    // 编码的是被移除的「路由各一层 + 静止时透明」方案，实际只找到 1 个。
    // 这里守的不变式是：任何时刻都只有一层，杜绝「重复叠加」。
    expect(find.byType(AppBackground), findsOneWidget,
        reason: '壁纸只允许全局单层，路由不得自带一层');
    expect(
      find.ancestor(
        of: find.byType(AppBackground),
        matching: find.byType(Opacity),
      ),
      findsNothing,
      reason: '单层方案不需要路由级透明淡出',
    );

    innerNavigator.currentState!.push(MaterialPageRoute<void>(
      builder: (_) => const Center(child: Text('下一页')),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    // 过渡中同样只允许一层（旧方案会在这里新增一层并淡入）
    expect(find.byType(AppBackground), findsOneWidget,
        reason: '路由过渡期间也不得新增壁纸层');
    await tester.pumpAndSettle();
    final afterTransition = tester.widgetList<Opacity>(
      find.ancestor(
        of: find.byType(AppBackground),
        matching: find.byType(Opacity),
      ),
    );
    expect(afterTransition.every((opacity) => opacity.opacity == 0), isTrue);
  });
}
