// [Luolin] F-017 取链诊断详情弹窗
// 展示某歌曲最近一次取链：走哪条源、耗时、失败尝试。
import 'package:flutter/material.dart';

import '../../services/lin/lin_resolve_tracer.dart';

void showLinResolveTraceSheet(BuildContext context, String songId, String title) {
  final trace = LinResolveTracer.instance.of(songId);
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => LinResolveTraceSheet(trace: trace, title: title),
  );
}

class LinResolveTraceSheet extends StatelessWidget {
  final LinResolveTrace? trace;
  final String title;
  const LinResolveTraceSheet({super.key, required this.trace, required this.title});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return DraggableScrollableSheet(
      expand: false, initialChildSize: 0.5, maxChildSize: 0.85, minChildSize: 0.3,
      builder: (ctx, scrollCtrl) => ListView(
        controller: scrollCtrl,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Center(child: Container(width: 40, height: 4,
            decoration: BoxDecoration(color: cs.onSurfaceVariant.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 16),
          Text('取链诊断', style: tt.titleLarge),
          const SizedBox(height: 4),
          Text(title, style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            maxLines: 1, overflow: TextOverflow.ellipsis),
          const SizedBox(height: 16),
          if (trace == null)
            Padding(padding: const EdgeInsets.all(24),
              child: Center(child: Text('暂无取链记录，播放后查看',
                style: TextStyle(color: cs.onSurfaceVariant)))),
          if (trace != null) ...[
            _kv(cs, tt, '结果', trace!.ok ? '成功' : '失败'),
            _kv(cs, tt, '最终音源', trace!.finalScriptId ?? '—'),
            _kv(cs, tt, '音质', trace!.attempts.isNotEmpty ? trace!.attempts.last.quality : '—'),
            _kv(cs, tt, '总耗时', trace!.totalMs.toString() + ' ms'),
            _kv(cs, tt, '是否切源', trace!.switchedSource ? '是（已自动切换，用户无感）' : '否'),
            _kv(cs, tt, '时间', trace!.at.toLocal().toString().split('.').first),
            const SizedBox(height: 12),
            Text('尝试过程', style: tt.titleSmall),
            const SizedBox(height: 8),
            ...trace!.attempts.asMap().entries.map((e) {
              final a = e.value;
              return ListTile(
                dense: true,
                leading: CircleAvatar(radius: 12,
                  backgroundColor: (a.ok ? cs.primary : cs.error).withValues(alpha: 0.15),
                  child: Icon(a.ok ? Icons.check : Icons.close, size: 14,
                    color: a.ok ? cs.primary : cs.error)),
                title: Text(a.scriptId + ' · ' + a.platform.toUpperCase()),
                subtitle: Text(a.ok
                    ? '成功 · ' + a.elapsedMs.toString() + 'ms'
                    : (a.failDetail ?? '失败') + ' · 已跳过，本条不受影响',
                  style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
              );
            }),
          ]
        ],
      ),
    );
  }

  Widget _kv(ColorScheme cs, TextTheme tt, String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 80, child: Text(k, style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant))),
      Expanded(child: Text(v, style: tt.bodyMedium)),
    ]),
  );
}