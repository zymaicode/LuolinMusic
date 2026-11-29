// [Luolin] F-027 音源治理可视化面板（PRD F-027 / ARD T-096）
// 可视化治理层三模块：音源池 / 健康度 / 候选池，并提供受控管理（启停/清理）。
// 只读展示 + 受控操作，不自动改变播放决策（R-2 不静默切源）。
// 铁律10可逆：删除本文件 + 移除路由/入口即回到原状。

import 'package:flutter/material.dart';

import '../../data/repositories/candidate_pool.dart';
import '../../services/lin/luolin_source_service.dart';

class LinGovernancePage extends StatefulWidget {
  const LinGovernancePage({super.key});
  @override
  State<LinGovernancePage> createState() => _LinGovernancePageState();
}

class _LinGovernancePageState extends State<LinGovernancePage> {
  void _refresh() => setState(() {});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final svc = LuolinSourceService.instance;
    final scripts = svc.loadedScripts;
    final health = svc.healthSnapshot();
    final pool = CandidatePool.instance.snapshot();
    final healthByScript = <String, List<LinHealthSnapshot>>{};
    for (final h in health) {
      healthByScript.putIfAbsent(h.scriptId, () => []).add(h);
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('音源治理'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), tooltip: '刷新', onPressed: _refresh),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          _sectionHeader(cs, Icons.library_music_outlined, '音源池',
              scripts.length.toString() + ' 个源 · ' + svc.enabledScripts.length.toString() + ' 个启用'),
          if (scripts.isEmpty) _empty(cs, '暂无音源，去音源页导入'),
          ...scripts.entries.map((e) => _sourceCard(cs, svc, e.key, e.value,
              healthByScript[e.key] ?? const <LinHealthSnapshot>[])),
          const SizedBox(height: 8),
          _sectionHeader(cs, Icons.health_and_safety_outlined, '健康度',
              health.length.toString() + ' 个 源×平台 组合（最差在前）'),
          // [Luolin] F-011 健康度统计
          _buildHealthStats(cs, Theme.of(context).textTheme, health),
          if (health.isEmpty) _empty(cs, '暂无取链记录，播放洛林歌曲后生成'),
          ...health.take(20).map((h) => _healthTile(cs, h)),
          const SizedBox(height: 8),
          _sectionHeader(cs, Icons.hub_outlined, '候选池',
              pool.recordingCount.toString() + ' 组同曲 · ' + pool.entryCount.toString() + ' 个副本'),
          OutlinedButton.icon(
            icon: const Icon(Icons.cleaning_services_outlined, size: 18),
            label: const Text('清理过期候选'),
            onPressed: () {
              final n = CandidatePool.instance.prune();
              _refresh();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('已清理 ' + n.toString() + ' 个过期/超限候选')));
            },
          ),
          if (pool.recordings.isEmpty) _empty(cs, '候选池为空，搜索洛林歌曲后自动归池'),
          ...pool.recordings.take(20).map((r) => _candidateTile(cs, r)),
        ],
      ),
    );
  }

  Widget _sectionHeader(ColorScheme cs, IconData icon, String title, String sub) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 12, 4, 8),
    child: Row(children: [
      Icon(icon, size: 20, color: cs.primary),
      const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        Text(sub, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
      ])),
    ]),
  );

  Widget _empty(ColorScheme cs, String text) => Padding(
    padding: const EdgeInsets.all(20),
    child: Center(child: Text(text, style: TextStyle(color: cs.onSurfaceVariant))),
  );

  Widget _sourceCard(ColorScheme cs, LuolinSourceService svc, String id,
      Map<String, dynamic> caps, List<LinHealthSnapshot> hs) {
    final enabled = svc.enabledScripts.contains(id);
    final platforms = caps.keys.toList()..sort();
    final totalOk = hs.fold<int>(0, (a, h) => a + h.totalOk);
    final totalFail = hs.fold<int>(0, (a, h) => a + h.totalFail);
    final openCount = hs.where((h) => h.isOpen).length;
    final rate = totalOk + totalFail == 0 ? '—' : (totalOk * 100 / (totalOk + totalFail)).round().toString() + '%';
    var sub = '成功率 ' + rate + ' · 成功 ' + totalOk.toString() + ' / 失败 ' + totalFail.toString();
    if (openCount > 0) sub += ' · ' + openCount.toString() + ' 平台熔断';
    return Card(child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(id.replaceFirst('builtin:', ''),
            style: const TextStyle(fontWeight: FontWeight.bold))),
          Switch(value: enabled, onChanged: (v) {
            if (v) svc.enableScript(id); else svc.disableScript(id);
            _refresh();
          }),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 6, children: [
          for (final p in platforms)
            Chip(label: Text(p), visualDensity: VisualDensity.compact,
              labelStyle: const TextStyle(fontSize: 11)),
        ]),
        const SizedBox(height: 6),
        Text(sub, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
      ]),
    ));
  }

  /// [Luolin] F-011 健康度统计：平均成功率/熔断数/待验证数。

  Widget _buildHealthStats(ColorScheme cs, TextTheme tt,

      List<LinHealthSnapshot> hs) {

    if (hs.isEmpty) return const SizedBox.shrink();

    final withData = hs.where((h) => h.totalOk + h.totalFail > 0).toList();

    final avg = withData.isEmpty

        ? 0.0

        : withData.map((h) => h.successRate).reduce((a, b) => a + b) /

            withData.length;

    final open = hs.where((h) => h.isOpen).length;

    final stale = hs.where((h) => h.needsRevalidation).length;

    return Padding(

      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),

      child: Text(

        '平均成功率 ' + (avg * 100).round().toString() + '% · 熔断 ' +

            open.toString() + ' · 待验证 ' + stale.toString(),

        style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),

      ),

    );

  }


  Widget _healthTile(ColorScheme cs, LinHealthSnapshot h) {
    final color = h.isOpen ? cs.error : (h.needsRevalidation ? cs.tertiary : cs.onSurface);
    final rate = (h.successRate * 100).round().toString();
    var sub = '成功 ' + h.totalOk.toString() + ' / 失败 ' + h.totalFail.toString() + ' / 连败 ' + h.consecutiveFails.toString();
    if (h.isOpen) sub += ' · 熔断中';
    if (h.needsRevalidation) sub += ' · 待验证';
    return ListTile(
      dense: true,
      leading: CircleAvatar(radius: 16, backgroundColor: color.withValues(alpha: 0.15),
        child: Text(rate, style: TextStyle(fontSize: 11, color: color))),
      title: Text(h.scriptId.replaceFirst('builtin:', '') + ' · ' + h.platform),
      subtitle: Text(sub, style: const TextStyle(fontSize: 11)),
    );
  }

  Widget _candidateTile(ColorScheme cs, RecordingSummary r) => ListTile(
    dense: true,
    leading: CircleAvatar(radius: 16, child: Text(r.copies.toString(),
      style: const TextStyle(fontSize: 11))),
    title: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(r.artist + ' · 最佳 ' + r.bestScore.toString() + '分 · ' + r.platforms.join('/'),
      maxLines: 1, overflow: TextOverflow.ellipsis,
      style: const TextStyle(fontSize: 11)),
  );
}