import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/models/song.dart';
import 'lin_runtime.dart';
import 'luolin_source_service.dart';

/// [Luolin] 双源并列搜索（决策 R35 / PRD §4.1 / TRD §23）。
///
/// 职责：把「洛林音源池」的搜索结果转成 [Song]，供搜索页**并列**追加到酷狗结果之后。
///
/// 三条红线：
///  - **不去重、不合并**：同一首歌两源都有 → 两条都保留（方案 A，这是 Feature 不是 Bug）
///  - **不伪装来源**：每条必须带 `sourceTag`，UI 如实标注（R-3/R-5）
///  - **不替用户决定**：这里只提供候选，点哪条由用户决定（R-4）
///
/// 铁律 10（可逆性）：删除本文件 + 撤销 search_page 的一处调用即回到原状。
class LuolinSearchService {
  LuolinSearchService._();
  static final LuolinSearchService instance = LuolinSearchService._();

  /// 洛林源可参与搜索的平台（与 musicSdk 的 search 能力对齐）。
  /// 注意：用户导入的落雪脚本**只提供取链**，不提供搜索 —— 因此这里只用内置搜索能力。
  static const List<String> _platforms = ['kg', 'kw', 'tx', 'mg'];

  /// 单平台搜索预算。
  ///
  /// 为什么是 6s 而不是 1.5s：首次搜索要冷启动 WebView + 载入 304KB bundle
  /// + 依赖打桩（真机实测冷启动 ~1.5s），1.5s 预算会导致**首次搜索必定超时**。
  /// 关键点是**不阻塞酷狗首屏**（并发 + 晚到追加），因此预算可以放宽。
  static const Duration _budget = Duration(milliseconds: 6000);

  /// 结果上限（与酷狗首屏对齐，避免列表过长）。
  static const int _limit = 20;

  /// 最近一次搜索诊断（不做持久化，仅日志/面板用）。
  final Map<String, String> lastErrors = <String, String>{};
  final Map<String, int> lastLatencyMs = <String, int>{};

  /// 并发搜索多个洛林平台，合并成一条 Song 列表（保持平台顺序，稳定可预测）。
  ///
  /// 返回空列表表示：洛林源关闭 / 无可用平台 / 全部失败 —— **不影响酷狗结果**。
  Future<List<Song>> searchAll(String keyword) async {
    lastErrors.clear();
    lastLatencyMs.clear();

    if (!LuolinSourceService.instance.enabled) {
      debugPrint('[LinSearch] 洛林源已关闭，跳过并列搜索');
      return const <Song>[];
    }
    if (keyword.trim().isEmpty) return const <Song>[];

    final sw = Stopwatch()..start();
    final futures = <Future<List<Song>>>[];
    for (final platform in _platforms) {
      futures.add(_searchOne(platform, keyword));
    }

    // 各平台独立失败互不影响（Future.wait 关闭 eagerError，收集全部结果）
    final chunks = await Future.wait(futures, eagerError: false);
    final out = <Song>[];
    for (final c in chunks) {
      out.addAll(c);
    }
    debugPrint('[LinSearch] "$keyword" => ${out.length} 条，耗时 ${sw.elapsedMilliseconds}ms'
        '（各平台: ${lastLatencyMs.entries.map((e) => "${e.key}=${e.value}ms").join(", ")}）');
    return out;
  }

  Future<List<Song>> _searchOne(String platform, String keyword) async {
    final sw = Stopwatch()..start();
    try {
      final res = await LinRuntime.instance
          .search(platform, keyword, page: 1, limit: _limit)
          .timeout(_budget);
      lastLatencyMs[platform] = sw.elapsedMilliseconds;

      if (res['ok'] != true) {
        lastErrors[platform] = res['error']?.toString() ?? '未知错误';
        debugPrint('[LinSearch] $platform 失败: ${lastErrors[platform]}');
        return const <Song>[];
      }
      final data = res['data'];
      final list = (data is Map) ? data['list'] : (res['list']);
      if (list is! List) return const <Song>[];

      final songs = <Song>[];
      for (final raw in list) {
        if (raw is! Map) continue;
        final s = _toSong(Map<String, dynamic>.from(raw), platform);
        if (s != null) songs.add(s);
      }
      return songs;
    } on TimeoutException {
      lastLatencyMs[platform] = sw.elapsedMilliseconds;
      lastErrors[platform] = '超时（${_budget.inMilliseconds}ms）';
      debugPrint('[LinSearch] $platform 超时');
      return const <Song>[];
    } catch (e) {
      lastLatencyMs[platform] = sw.elapsedMilliseconds;
      lastErrors[platform] = e.toString();
      debugPrint('[LinSearch] $platform 异常: $e');
      return const <Song>[];
    }
  }

  /// musicSdk 搜索结果 → Song。
  ///
  /// musicSdk 各平台字段已归一（`name` / `singer` / `albumName` / `interval` / `_interval`
  /// / `hash` / `songmid` / `albumAudioId` / `types`），可直接映射。
  static Song? _toSong(Map<String, dynamic> raw, String platform) {
    final name = (raw['name'] ?? '').toString().trim();
    if (name.isEmpty) return null;

    final id = (raw['hash'] ?? raw['songmid'] ?? '').toString();
    if (id.isEmpty) return null;

    final interval = raw['_interval'];
    final seconds = interval is num ? interval.toInt() : 0;

    return Song(
      id: id,
      title: name,
      artist: (raw['singer'] ?? '').toString(),
      album: (raw['albumName'] ?? '').toString(),
      duration: Duration(seconds: seconds),
      isOnline: true,
      albumId: raw['albumId']?.toString(),
      albumAudioId: raw['albumAudioId']?.toString(),
      artworkUri: raw['img']?.toString(),
      // 关键：标记来源，供 UI 如实标注 + 播放时按该源取链
      sourceTag: 'lin:$platform:$platform',
    );
  }
}
