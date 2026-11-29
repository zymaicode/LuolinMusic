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
import 'lin_url_probe.dart';
import 'lin_dispatch_scheduler.dart'; // [Luolin] 智能调度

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
  // [Luolin] F-017：本次取链的各源失败尝试（供诊断解释）
  final List<String> attemptLog;

  const LinResolveResult({
    required this.platform,
    required this.quality,
    required this.scriptId,
    required this.elapsedMs,
    this.url,
    this.failure,
    this.failureDetail,
    this.attemptLog = const <String>[],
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
  // [Luolin] 成功率历史（趋势曲线数据源，最近 N 次，进程内不持久化）。
  final List<double> rateHistory = <double>[];
  static const _maxHistory = 12;
  void _pushHistory() {
    rateHistory.add(successRate);
    if (rateHistory.length > _maxHistory) rateHistory.removeAt(0);
  }

  bool get isOpen => openUntil != null && DateTime.now().isBefore(openUntil!);

  // [Luolin] 巡检闭环（T-081）：超过 24h 未成功验证 → 标记「待验证」，
  // 但绝不自动判死/删除（R-5）。全源面板与音源页据此显示提示。
  static const revalidateAfter = Duration(hours: 24);
  bool get needsRevalidation {
    if (totalOk == 0) return true; // 从未成功过
    if (lastOkAt == null) return true;
    return DateTime.now().difference(lastOkAt!) > revalidateAfter;
  }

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
    _pushHistory();
  }

  void recordFail({bool countsTowardHealth = true}) {
    if (!countsTowardHealth) return;  // RIGHT 类不计健康度（TRD §5）
    totalFail++;
    consecutiveFails++;
    lastFailAt = DateTime.now();
    _pushHistory();
    if (consecutiveFails >= _threshold) {
      openUntil = DateTime.now().add(_cooldown);
    }
  }
}

/// 单源×平台的健康度只读快照（供治理面板展示）。
class LinHealthSnapshot {
  final String scriptId;
  final String platform;
  final int totalOk;
  final int totalFail;
  final int consecutiveFails;
  final bool isOpen;
  final bool needsRevalidation;
  final double successRate;
  final DateTime? lastOkAt;
  final List<double> rateHistory; // [Luolin] 趋势曲线数据
  const LinHealthSnapshot({required this.scriptId, required this.platform,
    required this.totalOk, required this.totalFail, required this.consecutiveFails,
    required this.isOpen, required this.needsRevalidation,
    required this.successRate, required this.lastOkAt, required this.rateHistory});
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
  // [Luolin] 4s→8s：部分聚合源脚本较大(600KB+)，WebView执行+取链需要更久；
  // 抢答是首个成功者胜出，延长预算只增加兜底时间，不拖慢快速源。
  static const Duration _budget = Duration(milliseconds: 8000);

  Map<String, Map<String, dynamic>> get loadedScripts => Map.unmodifiable(_caps);

  LinSourceHealth healthOf(String scriptId, String platform) =>
      _health.putIfAbsent('$scriptId|$platform', () => LinSourceHealth());

  /// [Luolin] F-027 全部 (源,平台) 健康度只读快照。
  /// 只遍历已存在的 _health 键，不调用 healthOf（避免 putIfAbsent 创建空条目污染）。
  List<LinHealthSnapshot> healthSnapshot() {
    final out = <LinHealthSnapshot>[];
    for (final e in _health.entries) {
      final parts = e.key.split('|');
      if (parts.length != 2) continue;
      final h = e.value;
      out.add(LinHealthSnapshot(
        scriptId: parts[0], platform: parts[1],
        totalOk: h.totalOk, totalFail: h.totalFail,
        consecutiveFails: h.consecutiveFails, isOpen: h.isOpen,
        needsRevalidation: h.needsRevalidation,
        successRate: h.successRate, lastOkAt: h.lastOkAt,
    rateHistory: List<double>.from(h.rateHistory),
      ));
    }
    out.sort((a, b) => a.successRate.compareTo(b.successRate)); // 最差在前
    return out;
  }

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
    final capable = <MapEntry<String, List<String>>>[]; // id -> qualitys
    for (final e in _caps.entries) {
      final id = e.key;
      if (!enabledScripts.contains(id)) continue;
      final cap = e.value[platform];
      if (cap is! Map) continue;
      if ((cap['actions'] as List?)?.contains('musicUrl') != true) continue;
      final qs = (cap['qualitys'] as List?)?.cast<String>() ?? const <String>[];
      capable.add(MapEntry(id, qs));
    }
    // 先按质量过滤；若没有任何源声明支持该质量，放宽为全部可用源
    // （源会按自己支持的质量取链，避免声明差异导致"无启用的源"全军覆没）。
    var out = capable.where((e) => e.value.isEmpty || e.value.contains(quality))
        .map((e) => e.key).toList();
    if (out.isEmpty) out = capable.map((e) => e.key).toList();
    // [Luolin] 智能调度：用调度器动态评分替代单纯 successRate 排序，
    // 综合健康度/新鲜度/失败次数/冷却，并记录决策供治理面板可视化。
    final candidates = out.map((id) {
      final h = healthOf(id, platform);
      return DispatchCandidate(
        id: id, successRate: h.successRate, consecutiveFails: h.consecutiveFails,
        lastOkAt: h.lastOkAt, circuitOpen: h.isOpen, totalAttempts: h.totalOk + h.totalFail,
      );
    }).toList();
    final ranked = LinDispatchScheduler.instance.rank(platform, candidates);
    return ranked.map((e) => e.$1).toList();
  }

  /// [Luolin] 按源实际声明的 qualitys，选不高于请求档位的最高质量。
  /// 请求 hires 但源只支持 flac → 用 flac（如实标注，R-3 不虚标）。
  static const _qualityRank = ['128k','320k','flac','hires','flac24bit'];
  String _bestQualityFor(String id, String platform, String requested) {
    final cap = _caps[id]?[platform];
    if (cap is! Map) return requested;
    final qs = (cap['qualitys'] as List?)?.cast<String>() ?? const <String>[];
    if (qs.isEmpty || qs.contains(requested)) return requested;
    final reqRank = _qualityRank.indexOf(requested);
    var best = qs.first;
    for (final q in qs) {
      final r = _qualityRank.indexOf(q);
      if (reqRank < 0 || (r >= 0 && r <= reqRank)) {
        if (r > _qualityRank.indexOf(best)) best = q;
      }
    }
    return best;
  }

  /// [Luolin] 巡检探活（T-081）：单独探测某个源某平台能否取到可播 URL。
  /// 用样本歌曲（晴天 kg hash）真实取链 + Range 探测，结果直接写入该源健康度。
  /// 只读不删数据（R-5）；失败/熔断只标注，交给 UI 引导用户处理。
  Future<bool> probeSource(String scriptId, String platform) async {
    if (!enabledScripts.contains(scriptId)) return false;
    final h = healthOf(scriptId, platform);
    if (h.isOpen) return false;
    // [Luolin] 修复治理失效（2026-11-29）：
    // ① 旧实现探活失败完全不记健康度 → needsRevalidation 永远true、面板数据不变；
    //    TRD §7.5 明确'探测失败按NET记 recordFail'，本实现对齐。
    // ② 单样本偶发失败会误熔断可用源 → 改为搜3条逐条试，任一通过即判可用；
    //    全部失败才记失败（连续3次巡检失败才熔断，与正常取链路口径一致）。
    try {
      final searchRes = await LinRuntime.instance.search(platform, '晴天', page: 1, limit: 3)
          .timeout(const Duration(seconds: 8));
      final sData = searchRes['data'];
      final sList = sData is Map ? (sData['list'] ?? sData['songs']) : null;
      if (sList is! List || sList.isEmpty) {
        h.recordFail();
        debugPrint('[LinBoot] 探活 $scriptId/$platform 搜索无结果(记失败)');
        return false;
      }
      final samples = sList.whereType<Map>().take(3).toList();
      for (final raw in samples) {
        final sample = Map<String, dynamic>.from(raw);
        final sampleSource = (sample['source'] ?? platform).toString();
        try {
          final res = await LinRuntime.instance.dispatch(scriptId, {
            'source': sampleSource,
            'action': 'musicUrl',
            'info': {'type': '128k', 'musicInfo': sample},
          }).timeout(const Duration(seconds: 8));
          final url = _extractUrl(res);
          if (url == null) continue; // 这条样本取不到，试下一条（单条不计失败）
          final probe = await LinUrlProbe.instance.probe(url, timeout: const Duration(seconds: 5));
          if (probe.ok) {
            h.recordOk(); // 任一样本探测通过 → 源可用
            debugPrint('[LinBoot] 探活 $scriptId/$platform => OK (样本${samples.indexOf(raw)+1})');
            return true;
          }
        } catch (_) { continue; } // 单条异常试下一条
      }
      // 所有样本都取不到可播 URL → 源确实有问题，按 NET 记失败（TRD §7.5）
      h.recordFail();
      debugPrint('[LinBoot] 探活 $scriptId/$platform => 失败(${samples.length}样本均不可播,记健康度)');
      return false;
    } catch (_) {
      h.recordFail();
      debugPrint('[LinBoot] 探活 $scriptId/$platform 异常(按NET记健康度)');
      return false;
    }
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
    // [Luolin] 并发抢答（T-022 / TRD §7.3）：同 platform 多源并发，
    // 首个「内容级探测通过」者获胜，其余在途回包由 callId 机制丢弃。
    // 只在同一 platform 内抢答，不跨平台借用（R-2）。
    final usable = <String>[];
    for (final id in candidates) {
      if (healthOf(id, platform).isOpen) continue;
      usable.add(id);
      if (usable.length >= 4) break; // [Luolin] 并发上限4（5源里剔除熔断，给可用源更多机会）
    }
    if (usable.isEmpty) {
      return LinResolveResult(
        platform: platform, quality: quality, scriptId: '', elapsedMs: 0,
        failure: LinFailKind.none, failureDetail: '所有候选源均熔断中',
      );
    }

    final winner = Completer<LinResolveResult>();
    final failLog = <String>[];
    var settled = false;

    for (final id in usable) {
      // 每个源独立跑：dispatch → 取 URL → Range 探测；成功则抢占 winner。
      () async {
        final h = healthOf(id, platform);
        // [Luolin] 按源实际支持质量取链（请求hires但源只到flac→用flac，R-3不虚标）
        final effectiveQ = _bestQualityFor(id, platform, quality);
        try {
          final remain = deadline.difference(DateTime.now()).inMilliseconds;
          if (remain <= 0) return;
          final res = await LinRuntime.instance.dispatch(id, {
            'source': platform,
            'action': 'musicUrl',
            'info': {'type': effectiveQ, 'musicInfo': musicInfo},
          }).timeout(Duration(milliseconds: remain));

          final url = _extractUrl(res);
          if (url == null) {
            final e = res['error']?.toString() ?? '未返回 URL';
            h.recordFail(); failLog.add('$id: $e');
            debugPrint('[Lin] $id $platform/$quality 失败: $e');
            return;
          }
          final remainProbe = deadline.difference(DateTime.now());
          final probe = await LinUrlProbe.instance.probe(
            url, timeout: remainProbe < const Duration(milliseconds: 800)
                ? const Duration(milliseconds: 800) : remainProbe,
          );
          if (!probe.ok) {
            final e = '探测失败: ${probe.verdict.name} (${probe.status})';
            h.recordFail(); failLog.add('$id: $e');
            debugPrint('[Lin] $id $platform/$quality $e');
            return;
          }
          if (!settled) {
            settled = true;
            h.recordOk();
            if (!winner.isCompleted) {
              winner.complete(LinResolveResult(
                platform: platform, quality: effectiveQ, scriptId: id,
                url: url, elapsedMs: sw.elapsedMilliseconds,
                attemptLog: List.unmodifiable(failLog), // [Luolin] F-017
              ));
            }
          }
        } catch (e) {
          h.recordFail(); failLog.add('$id: $e');
          debugPrint('[Lin] $id 异常: $e');
        }
      }();
    }

    // 等胜出者；预算耗尽仍无成功则汇总失败原因。
    final remainMs = deadline.difference(DateTime.now()).inMilliseconds;
    try {
      return await winner.future.timeout(
        Duration(milliseconds: remainMs > 0 ? remainMs : 1),
        onTimeout: () => LinResolveResult(
          platform: platform, quality: quality, scriptId: '',
          elapsedMs: sw.elapsedMilliseconds,
          failure: _classify(failLog.isEmpty ? '预算耗尽' : failLog.last),
          failureDetail: failLog.isEmpty ? '预算耗尽' : failLog.join(' | '),
          attemptLog: List.unmodifiable(failLog), // [Luolin] F-017
        ),
      );
    } catch (_) {
      return LinResolveResult(
        platform: platform, quality: quality, scriptId: '',
        elapsedMs: sw.elapsedMilliseconds,
        failure: LinFailKind.srv, failureDetail: failLog.join(' | '),
      );
    }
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
