import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_dimens.dart';
import '../../services/lin/luolin_source_service.dart';

/// 洛林音源池入口卡片（F-026 三入口之一：我的页）。
///
/// 为什么是卡片而不是 ListTile：音源池是一等公民功能（PRD:281），
/// 与酷狗源同级，需要一个有视觉权重的入口，而不是埋在设置列表里。
///
/// 风格复用 md3 现有 Card + AppSpacing + CardTheme，不自造视觉。
class LuolinSourcePoolCard extends StatelessWidget {
  const LuolinSourcePoolCard({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final svc = LuolinSourceService.instance;
    final srcCount = svc.loadedScripts.length;
    final on = svc.enabled;

    final subtitle = !on
        ? '已关闭 · 搜索结果只显示酷狗'
        : srcCount == 0
            ? '未加载音源 · 与酷狗同级并列展示'
            : '已加载 $srcCount 个源 · 与酷狗同级并列展示';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        leading: CircleAvatar(
          backgroundColor: cs.primaryContainer,
          child: Icon(Icons.extension_outlined, color: cs.onPrimaryContainer),
        ),
        title: Text(
          '洛林音源',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        trailing: Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
        onTap: onTap,
      ),
    );
  }
}
