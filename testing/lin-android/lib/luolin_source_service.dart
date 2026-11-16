// [Luolin] 洛林音源服务（Android）—— 与酷狗源**同级并列**的取链提供者
//
// 语义（决策 R35，2026-11-16 定调）：
//   · 酷狗源与洛林源**同级**，谁也不是谁的补充。本服务不判断"酷狗是否失败"，
//     只负责回答一个问题：**给定 (平台, 歌曲, 音质)，洛林源能不能给出一个 URL**。
//   · 结果由调用方（搜索层/播放层）作为**并列候选**呈现，不做自动顶替。
//   · 每源独立健康度与熔断：一源失败/熔断不影响另一源（故障隔离，红线级）。
//   · 失败要**如实返回原因**，不是静默返回 null —— UI 需要展示"该源不可用"。
//
// 红线：
//   R-2 不静默替换版本：调用方必须传入 musicInfo，用于源脚本精确定位同一首歌；
//       本服务不做任何跨平台"猜"匹配。
//   R-5 不删除用户数据：本服务只读，不写任何存储。
//
// 铁律 10（可逆性）：删除本文件 + 移除调用点即回到原状。

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../kugou_api/kugou_models.dart';
import '../lin/lin_runtime.dart';

/// 取链失败分类（与 TRD §5 失败分类对齐）。
enum LinFailKind {
  net,   // 网络不可达
  auth,  // 需要账号/权益
  gone,  // 资源已失效
  srv,   // 源服务异常（5xx / 503）
  rate,  // 限流
  right, // 权益不足（不算源故障，不计健康度）
  none,  // 无源支持该平台/音质
}

/// 一次取链的结果。失败时 [url] 为空且 [failure] 非空。
class LinResolveResult {
  final String platform;   // kg / kw / tx / wy / mg
  final String quality;
  final String? url;
  final String scriptId;
  final int elapsedMs;
  final LinFailKind? failure;
  final String? failureDetail;

  const LinResolveResult({
    required this.platform,
    required this.quality,
    required this.scriptId,
    required this.elapsedMs,
    this.url,
    this.failure,
    this.failureDetail,
  });

  bool get ok => url != null && url!.isNotEmpty;

  @override
  String toString() => ok
      ? 'LinResolve($platform/$quality via $scriptId, ${elapsedMs}ms)'
      : 'LinResolve($platform/$quality via $scriptId FAILED ${failure?.name}: $failureDetail)';
}

/// 单源健康度（键 = scriptId|platform）。
class LinSourceHealth {
  int consecutiveFails = 0;
  int totalOk = 0;
  int totalFail = 0;
  DateTime? lastOkAt;
  DateTime? lastFailAt;
  DateTime? openUntil;  // 熔断到期时间；null 表示未熔断

  bool get isOpen => openUntil != null && DateTime.now().isBefore(openUntil!);

  double get successRate {
    final t = totalOk + totalFail;
    return t == 0 ? 1.0 : totalOk / t;
  }

  /// 连续失败 3 次 → 熔断 10 分钟（与 TRD §7.5 一致）。
  static const int _threshold = 3;
  static const Duration _cooldown = Duration(minutes: 10);

  void recordOk() {
    totalOk++;
    consecutiveFails = 0;
    lastOkAt = DateTime.now();
    openUntil = null;
  }

  void recordFail({bool countsTowardHealth = true}) {
    if (!countsTowardHealth) return;  // RIGHT 类不计健康度（TRD §5）
    totalFail++;
    consecutiveFails++;
    lastFailAt = DateTime.now();
    if (consecutiveFails >= _threshold) {
      openUntil = DateTime.now().add(_cooldown);
    }
  }
}

class LuolinSourceService {
  LuolinSourceService._();
  static final LuolinSourceService instance = LuolinSourceService._();

  /// scriptId -> 声明的能力 { platform: {actions, qualitys} }
  final Map<String, Map<String, dynamic>> _caps = {};

  /// 已启用脚本 id
  final Set<String> enabledScripts = <String>{};

  /// 健康度：键 'scriptId|platform'
  final Map<String, LinSourceHealth> _health = {};

  /// 洛林源总开关。默认 **开启**（R35：同级并列是默认形态，不是可选加强）。
  /// 关闭后搜索结果只显示酷狗条目，但已导入数据全部保留。
  bool enabled = true;

  /// 单次取链预算（条目级，不影响搜索渲染）。
  static const Duration _budget = Duration(milliseconds: 4000);

  Map<String, Map<String, dynamic>> get loadedScripts => Map.unmodifiable(_caps);

  LinSourceHealth healthOf(String scriptId, String platform) =>
      _health.putIfAbsent('$scriptId|$platform', () => LinSourceHealth());

  void enableScript(String id) {
    enabledScripts.add(id);
    debugPrint('[Lin] enableScript: $id (total=${enabledScripts.length})');
  }

  void disableScript(String id) {
    enabledScripts.remove(id);
    debugPrint('[Lin] disableScript: $id (total=${enabledScripts.length})');
  }

  /// 清空全部已加载脚本（重新扫描前调用，避免旧能力残留）。
  void clearAll() {
    _caps.clear();
    enabledScripts.clear();
    _health.clear();
    debugPrint('[Lin] clearAll');
  }

  /// 卸载脚本（删除文件时调用）。
  void unregister(String id) {
    _caps.remove(id);
    enabledScripts.remove(id);
    _health.removeWhere((k, _) => k.startsWith('$id|'));
    debugPrint('[Lin] unregister: $id');
  }

  /// 加载脚本并 inited，返回声明的能力。
  Future<Map<String, dynamic>> loadScript(String id, String scriptText) async {
    final rt = LinRuntime.instance;
    final loaded = await rt.loadScript(id, scriptText, info: {'name': id});
    if (loaded['ok'] != true) {
      throw StateError('加载失败: ${loaded['error']}');
    }
    final inited = await rt.init(id);
    if (inited['ok'] != true) {
      throw StateError('inited 失败: ${inited['error']}');
    }
    final caps = Map<String, dynamic>.from(inited['sources'] as Map? ?? const {});
    _caps[id] = caps;
    enabledScripts.add(id);
    debugPrint('[Lin] loaded: ' + id + ' -> ' + caps.keys.join(','));
    return caps;
  }

  /// 该平台是否有可用（已启用且未熔断）的洛林源。
  bool hasSourceFor(String platform) {
    for (final id in _caps.keys) {
      if (!enabledScripts.contains(id)) continue;
      final cap = _caps[id]![platform];
      if (cap is! Map) continue;
      if ((cap['actions'] as List?)?.contains('musicUrl') != true) continue;
      if (healthOf(id, platform).isOpen) continue;
      return true;
    }
    return false;
  }

  /// 候选脚本（按健康度降序：成功率高的先试）。
  List<String> candidatesFor(String platform, String quality) {
    final out = <String>[];
    for (final e in _caps.entries) {
      final id = e.key;
      if (!enabledScripts.contains(id)) continue;
      final cap = e.value[platform];
      if (cap is! Map) continue;
      if ((cap['actions'] as List?)?.contains('musicUrl') != true) continue;
      final qs = (cap['qualitys'] as List?)?.cast<String>() ?? const <String>[];
      if (qs.isNotEmpty && !qs.contains(quality)) continue;
      out.add(id);
    }
    out.sort((a, b) =>
        healthOf(b, platform).successRate.compareTo(healthOf(a, platform).successRate));
    return out;
  }
  /// 对 (平台, 歌曲, 音质) 取链。**这是并列的一支，不是补足**。
  ///
  /// [musicInfo] 必须能唯一定位这首歌（kg 用 hash，其它平台用 songmid/copyrightId 等），
  /// 由调用方从该条搜索结果原样带入，禁止本服务自行推测。
  /// 返回失败结果时带 [LinFailKind]，供 UI 如实展示。
  Future<LinResolveResult> resolve({
    required String platform,
    required Map<String, dynamic> musicInfo,
    String quality = '128k',
  }) async {
    final sw = Stopwatch()..start();

    if (!enabled) {
      return LinResolveResult(
        platform: platform, quality: quality, scriptId: '', elapsedMs: 0,
        failure: LinFailKind.none, failureDetail: '洛林源已关闭',
      );
    }

    final candidates = candidatesFor(platform, quality);
    if (candidates.isEmpty) {
      return LinResolveResult(
        platform: platform, quality: quality, scriptId: '', elapsedMs: 0,
        failure: LinFailKind.none, failureDetail: '无启用的源支持 $platform/$quality',
      );
    }

    final deadline = DateTime.now().add(_budget);
    String? lastErr;
    String lastScript = candidates.first;

    for (final id in candidates) {
      lastScript = id;
      final h = healthOf(id, platform);
      if (h.isOpen) {
        lastErr = '该源熔断中（${h.consecutiveFails} 次连续失败）';
        continue;
      }
      if (DateTime.now().isAfter(deadline)) {
        lastErr = '预算耗尽';
        break;
      }
      try {
        final remain = deadline.difference(DateTime.now()).inMilliseconds;
        final res = await LinRuntime.instance.dispatch(id, {
          'source': platform,
          'action': 'musicUrl',
          'info': {'type': quality, 'musicInfo': musicInfo},
        }).timeout(Duration(milliseconds: remain));

        final url = _extractUrl(res);
        if (url == null) {
          lastErr = (res['error']?.toString() ?? '未返回 URL');
          h.recordFail();
          debugPrint('[Lin] $id $platform/$quality 失败: $lastErr');
          continue;
        }
        h.recordOk();
        final out = LinResolveResult(
          platform: platform, quality: quality, scriptId: id,
          url: url, elapsedMs: sw.elapsedMilliseconds,
        );
        debugPrint('[Lin] $out');
        return out;
      } catch (e) {
        lastErr = e.toString();
        h.recordFail();
        debugPrint('[Lin] $id 异常: $e');
      }
    }

    return LinResolveResult(
      platform: platform, quality: quality, scriptId: lastScript,
      elapsedMs: sw.elapsedMilliseconds,
      failure: _classify(lastErr), failureDetail: lastErr,
    );
  }

  /// 从 dispatch 结果里取 URL；校验必须是 http(s) 且不外带异常形式。
  static String? _extractUrl(Map<String, dynamic> res) {
    if (res['ok'] != true) return null;
    final result = res['result'];
    if (result is! Map) return null;
    final data = result['data'];
    if (data is! Map) return null;
    final url = data['url']?.toString() ?? '';
    if (url.isEmpty) return null;
    if (!url.startsWith('http://') && !url.startsWith('https://')) return null;
    return url;
  }

  /// 失败分类（粗糙但诚实：不猜，只按可判定特征归类）。
  static LinFailKind _classify(String? msg) {
    if (msg == null) return LinFailKind.srv;
    final m = msg.toLowerCase();
    if (m.contains('503') || m.contains('502') || m.contains('500')) return LinFailKind.srv;
    if (m.contains('401') || m.contains('403') || m.contains('无权') || m.contains('vip')) {
      return LinFailKind.right;
    }
    if (m.contains('404') || m.contains('下架') || m.contains('gone')) return LinFailKind.gone;
    if (m.contains('429') || m.contains('rate')) return LinFailKind.rate;
    if (m.contains('timeout') || m.contains('超时') || m.contains('socket')) return LinFailKind.net;
    return LinFailKind.srv;
  }

  /// 音质 -> 名义码率（仅供 UI 展示，真实码率以解码为准，禁止据此声称无损）。
  static int bitRateOf(String quality) {
    switch (quality) {
      case 'flac24bit':
        return 2000000;
      case 'flac':
        return 999000;
      case '320k':
        return 320000;
      default:
        return 128000;
    }
  }

  /// 包装成播放器可直接消费的类型。
  KugouPlayUrl toPlayUrl(LinResolveResult r) => KugouPlayUrl(
        url: r.url!,
        fileSize: 0,
        bitRate: bitRateOf(r.quality),
        quality: r.quality,
        isTrial: false,
      );
}
