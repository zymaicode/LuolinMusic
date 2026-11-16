// [Luolin] 洛林音源治理层 —— 落雪补足（Android）
//
// 设计依据（TRD §37.4 / 决策 R1）：
//   · 酷狗是主源，落雪只是补足；**绝不替换**已有结果
//   · 介入时机仅两种：① 酷狗全档失败 ② 只拿到试听片段
//   · 红线 R-2：不静默替换歌曲版本 —— 因此要求调用方提供 musicInfo 供源脚本定位，
//     且结果标注 fromLuolin=true，调用方可感知
//   · 红线 R-5：因源失效不删除用户数据 —— 本层只返回 null 或 URL，不碰任何数据
//
// 铁律 10（可逆性）：本文件是唯一入口，删除后调用方自动回到原有行为。
//
// 用法（在 KugouApiClient.getSongUrlWithFallback 末尾）：
//   final luolin = await LuolinFallbackService.instance.tryResolve(...);
//   if (luolin != null) return luolin;

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../kugou_api/kugou_models.dart';
import '../lin/lin_runtime.dart';

/// 落雪补足的结果来源信息。
class LuolinResolveTrace {
  final String source;      // kg / kw / tx / wy / mg
  final String quality;     // 实际音质
  final String scriptId;    // 提供该链接的源脚本
  final int elapsedMs;

  const LuolinResolveTrace({
    required this.source,
    required this.quality,
    required this.scriptId,
    required this.elapsedMs,
  });

  @override
  String toString() => 'LuolinResolveTrace($source/$quality via $scriptId, ${elapsedMs}ms)';
}

class LuolinFallbackService {
  LuolinFallbackService._();
  static final LuolinFallbackService instance = LuolinFallbackService._();

  /// 已加载的源脚本（id -> 声明能力）
  final Map<String, Map<String, dynamic>> _loaded = {};

  /// 总开关。默认关闭，由音源池页面打开（铁律 10：默认不改变宿主行为）。
  bool enabled = false;

  /// 已启用的源 id 集合（音源池页面维护；未在集合内的不参与补足）。
  final Set<String> enabledSources = <String>{};

  void enableSource(String id) {
    enabledSources.add(id);
    debugPrint('[Luolin] enableSource: $id (total=${enabledSources.length})');
  }

  void disableSource(String id) {
    enabledSources.remove(id);
    debugPrint('[Luolin] disableSource: $id (total=${enabledSources.length})');
  }

  /// 从内存中注销一个源（删除脚本时调用）。
  void unregisterSource(String id) {
    _loaded.remove(id);
    enabledSources.remove(id);
    debugPrint('[Luolin] unregisterSource: $id');
  }

  /// 最近一次解析的追踪信息（诊断用，不做持久化）。
  LuolinResolveTrace? lastTrace;

  /// 超时预算：补足是"兜底"，不能拖慢主流程。
  static const Duration _budget = Duration(milliseconds: 4000);

  Map<String, Map<String, dynamic>> get loadedScripts => Map.unmodifiable(_loaded);

  /// 加载一份源脚本并完成 inited。返回脚本声明的能力。
  Future<Map<String, dynamic>> loadSource(String id, String scriptText) async {
    final rt = LinRuntime.instance;
    final loaded = await rt.loadScript(id, scriptText, info: {'name': id});
    if (loaded['ok'] != true) {
      throw StateError('加载失败: ${loaded['error']}');
    }
    final inited = await rt.init(id);
    if (inited['ok'] != true) {
      throw StateError('inited 失败: ${inited['error']}');
    }
    final sources = Map<String, dynamic>.from(inited['sources'] as Map? ?? const {});
    _loaded[id] = sources;
    enabledSources.add(id); // 导入即启用，可在音源池页面关闭
    debugPrint('[Luolin] source loaded: $id -> ${sources.keys.join(",")}');
    return sources;
  }

  /// 尝试用落雪源补足。
  ///
  /// [musicInfo] 至少需含 name / singer / hash（kg 源）或 songmid（其他源）。
  /// [preferredSource] 通常与主源同平台（kg），避免跨平台版本差异。
  /// 返回 null 表示补足失败（调用方应保留原有失败/试听结果）。
  Future<KugouPlayUrl?> tryResolve({
    required Map<String, dynamic> musicInfo,
    String preferredSource = 'kg',
    String quality = '128k',
  }) async {
    if (!enabled || _loaded.isEmpty) return null;

    final sw = Stopwatch()..start();
    final deadline = DateTime.now().add(_budget);

    // 候选脚本：声明了该平台 + musicUrl 能力
    final candidates = <String>[];
    for (final entry in _loaded.entries) {
      final srcs = entry.value;
      final cap = srcs[preferredSource];
      if (cap is Map && (cap['actions'] as List?)?.contains('musicUrl') == true) {
        final qs = (cap['qualitys'] as List?)?.cast<String>() ?? const <String>[];
        if (qs.contains(quality)) candidates.add(entry.key);
      }
    }
    if (candidates.isEmpty) {
      debugPrint('[Luolin] 无可用源支持 $preferredSource/$quality');
      return null;
    }
    // 只使用用户启用的源（音源池页面的开关）
    final active = candidates.where(enabledSources.contains).toList();
    if (active.isEmpty) {
      debugPrint('[Luolin] 候选源均未启用: ${candidates.join(",")}');
      return null;
    }
    candidates
      ..clear()
      ..addAll(active);

    for (final id in candidates) {
      if (DateTime.now().isAfter(deadline)) {
        debugPrint('[Luolin] 预算耗尽（${sw.elapsedMilliseconds}ms）');
        break;
      }
      try {
        final remaining = deadline.difference(DateTime.now()).inMilliseconds;
        final res = await LinRuntime.instance
            .dispatch(id, {
              'source': preferredSource,
              'action': 'musicUrl',
              'info': {'type': quality, 'musicInfo': musicInfo},
            })
            .timeout(Duration(milliseconds: remaining));

        if (res['ok'] != true) {
          debugPrint('[Luolin] $id 失败: ${res['error']}');
          continue;
        }
        final result = res['result'];
        if (result is! Map) continue;
        final data = result['data'];
        if (data is! Map) continue;
        final url = data['url']?.toString() ?? '';
        if (url.isEmpty || !(url.startsWith('http://') || url.startsWith('https://'))) {
          debugPrint('[Luolin] $id 返回非法 URL: $url');
          continue;
        }
        lastTrace = LuolinResolveTrace(
          source: preferredSource,
          quality: quality,
          scriptId: id,
          elapsedMs: sw.elapsedMilliseconds,
        );
        debugPrint('[Luolin] 补足成功: $lastTrace');
        return KugouPlayUrl(
          url: url,
          fileSize: 0,
          bitRate: _bitRateOf(quality),
          quality: quality,
          isTrial: false,
        );
      } catch (e) {
        debugPrint('[Luolin] $id 异常: $e');
      }
    }
    return null;
  }

  /// 质量字符串 -> 名义码率（仅用于 UI 展示，真实码率以解码为准）。
  static int _bitRateOf(String quality) {
    switch (quality) {
      case 'flac24bit':
      case 'flac':
        return 999000;
      case '320k':
        return 320000;
      default:
        return 128000;
    }
  }
}