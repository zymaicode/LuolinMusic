// [Luolin] v0.4.0 StyleLin 黑胶唱片封面（PRD F-022）
// 网易云式黑胶：唱片 20s/圈匀速旋转 + 唱针落臂 + 中心标签。
// 角度纯函数 [linDiscAngle] 便于单测（不依赖 Flutter 帧）。
// 铁律10可逆：独立组件，删除即回到原状。

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/services/player_frame_driver.dart'; // [Luolin] 共享60fps节拍，避免Ticker空转
import '../../services/lin/lin_runtime.dart'; // [Luolin] getPic补封面
import '../../services/lin/luolin_source_service.dart'; // sourceTag判定
import '../../widgets/player_artwork_image.dart';

/// 匀速旋转角（弧度）：20s/圈；暂停时相位冻结（由调用方传冻结时刻）。
/// [elapsedMs] 为累计播放毫秒。纯函数，便于单测。
double linDiscAngle(int elapsedMs) => (elapsedMs / 20000.0) * 2 * math.pi;

/// 单帧角度增量（弧度）。[dtUs] 是微秒，[periodMs] 是毫秒——内部统一换算，
/// 防止单位混用导致转速错误（回归测试用）。
double linDiscAngleDelta(int dtUs, {int periodMs = 20000}) =>
    (dtUs / 1000.0 / periodMs) * 2 * math.pi;

/// 每圈毫秒数（PRD F-022：唱片 20s/圈）。
const int kLinDiscPeriodMs = 20000;

// [Luolin] 封面补取缓存：songId -> url（进程级，避免每次播放重复getPic）
final Map<String, String> _picCache = <String, String>{};

class LinDiscArtwork extends StatefulWidget {
  final String? artworkUri;
  final String? fallbackFilePath;
  final bool isPlaying;
  final double size;
  final Map<String, dynamic>? musicInfo; // [Luolin] 补封面用
  final String? sourceTag;                // [Luolin] lin:平台:平台
  const LinDiscArtwork({
    super.key, required this.artworkUri, this.fallbackFilePath,
    required this.isPlaying, required this.size,
    this.musicInfo, this.sourceTag,
  });

  @override
  State<LinDiscArtwork> createState() => _LinDiscArtworkState();
}

class _LinDiscArtworkState extends State<LinDiscArtwork> {
  // [Luolin] 修复卡顿：不用 AnimationController.repeat()（120Hz空转）。
  // 挂项目共享 PlayerFrameDriver：单一60fps节拍、后台熄屏自动停表。
  final ValueNotifier<double> _angle = ValueNotifier<double>(0.0);
  int _lastTickUs = 0;
  bool _bound = false;
  String? _resolvedArtwork;

  String? get _effectiveArtwork => widget.artworkUri ?? _resolvedArtwork;

  // [Luolin] 落雪搜索结果常无封面，用 getPic 补取（带缓存+失败静默）
  Future<void> _maybeFetchPic() async {
    if (widget.artworkUri != null || widget.musicInfo == null ||
        widget.sourceTag == null) return;
    final key = (widget.musicInfo!['hash'] ?? widget.musicInfo!['songmid'] ??
        widget.musicInfo!['id'] ?? '').toString();
    if (key.isEmpty) return;
    final cached = _picCache[key];
    if (cached != null) { if (mounted) setState(() => _resolvedArtwork = cached); return; }
    final parts = widget.sourceTag!.split(':');
    if (parts.length < 2) return;
    final url = await LinRuntime.instance.getPic(parts[1], widget.musicInfo!);
    if (url != null && url.isNotEmpty) {
      _picCache[key] = url;
      if (mounted) setState(() => _resolvedArtwork = url);
    }
  }

  void _onTick() {
    final now = DateTime.now().microsecondsSinceEpoch;
    if (_lastTickUs == 0) { _lastTickUs = now; return; }
    // [Luolin] 修转速bug：now 是微秒，kLinDiscPeriodMs 是毫秒，必须先换算，
    // 否则 dt(µs)/20000(ms) 会让转速快 1000 倍。钳制 64ms 防后台回来跳变。
    final dtMs = ((now - _lastTickUs) / 1000.0).clamp(0.0, 64.0);
    _lastTickUs = now;
    final next = _angle.value + linDiscAngleDelta((dtMs * 1000).round());
    _angle.value = next >= 2 * math.pi ? next - 2 * math.pi : next;
  }

  void _bind() {
    if (_bound || !widget.isPlaying) return;
    _lastTickUs = 0;
    PlayerFrameDriver.instance.addListener(_onTick);
    _bound = true;
  }

  void _unbind() {
    if (!_bound) return;
    PlayerFrameDriver.instance.removeListener(_onTick);
    _bound = false;
  }

  @override
  void initState() {
    super.initState();
    _bind();
    _resolvedArtwork = widget.artworkUri;
    _maybeFetchPic();
  }

  @override
  void didUpdateWidget(covariant LinDiscArtwork old) {
    super.didUpdateWidget(old);
    // [Luolin] 换歌：重置补取封面并重新尝试（即使播放状态没变）
    if (widget.artworkUri != old.artworkUri || widget.musicInfo != old.musicInfo) {
      _resolvedArtwork = widget.artworkUri;
      _maybeFetchPic();
    }
    if (widget.isPlaying == old.isPlaying) return;
    // 暂停冻结在当前角度（变速保角的"保角"），恢复续转
    if (widget.isPlaying) _bind(); else _unbind();
  }

  @override
  void dispose() { _unbind(); _angle.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final disc = widget.size;
    return SizedBox(
      width: disc, height: disc,
      child: Stack(alignment: Alignment.center, children: [
        // 黑胶唱片（旋转）
        // [Luolin] 性能：封面子树作为 child 原样透传，AnimatedBuilder 每帧只更新

        // Transform.rotate 的角度，不重建 BoxShadow/ClipOval/PlayerArtworkImage。

        AnimatedBuilder(

          animation: _angle,

          child: Container(

            width: disc, height: disc,

            decoration: BoxDecoration(shape: BoxShape.circle,

              boxShadow: [BoxShadow(color: cs.shadow.withValues(alpha: 0.35),

                blurRadius: 24, offset: const Offset(0, 10))]),

            child: ClipOval(

              child: PlayerArtworkImage(

                artworkUri: _effectiveArtwork,

                fallbackFilePath: widget.fallbackFilePath,

                fit: BoxFit.cover,

              ),

            ),

          ),

          builder: (context, child) => Transform.rotate(

            angle: _angle.value,

            child: child,

          ),

        ),
        // 中心标签（唱片轴心）
        Container(
          width: disc * 0.28, height: disc * 0.28,
          decoration: BoxDecoration(shape: BoxShape.circle,
            color: cs.surface,
            border: Border.all(color: cs.outlineVariant, width: 1)),
          child: Center(
            child: Icon(Icons.music_note, size: disc * 0.1,
              color: cs.onSurfaceVariant),
          ),
        ),
        // 唱针（播放时落臂到唱片，暂停时抬起）
        Positioned(
          top: -disc * 0.06, right: disc * 0.02,
          child: AnimatedRotation(
            turns: widget.isPlaying ? 0.06 : -0.12,
            duration: const Duration(milliseconds: 400), // PRD 切碟 400ms
            alignment: Alignment.topRight,
            child: _Tonearm(size: disc * 0.42, color: cs.onSurfaceVariant),
          ),
        ),
      ]),
    );
  }
}

class _Tonearm extends StatelessWidget {
  final double size; final Color color;
  const _Tonearm({required this.size, required this.color});
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size, height: size * 0.18,
    child: Stack(children: [
      Positioned(left: size * 0.55, top: size * 0.02,
        child: Container(width: size * 0.12, height: size * 0.12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle))),
      Positioned(left: 0, top: size * 0.07,
        child: Container(width: size * 0.6, height: size * 0.04,
          color: color)),
    ]),
  );
}