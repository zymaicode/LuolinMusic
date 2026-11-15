import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Android 端洛林运行时：用隐藏 WebView 承载第三方落雪音源脚本。
///
/// 关键约束（实测得出）：
///  1. webview_flutterAndroid 的 runJavaScriptReturningResult **无法解析 Promise**，
///     只会拿到 "Promise" 字符串。因此所有异步结果必须通过 JavaScriptChannel 回传。
///  2. JS 侧访问 Dart 只有 LinBridge.postMessage（单向），
///     Dart 侧回填用 controller.runJavaScript('__linBridgeResolve(...)')。
class LinRuntime {
  LinRuntime._();
  static final LinRuntime instance = LinRuntime._();

  WebViewController? _controller;
  bool _ready = false;
  Completer<void>? _readyCompleter;
  final StreamController<String> _logStream = StreamController<String>.broadcast();

  /// callId -> 等待结果
  final Map<String, Completer<String>> _callWaiters = <String, Completer<String>>{};
  /// JS 桥请求 reqId -> 等待 Dart 处理完
  final Map<String, Completer<String>> _bridgePending = <String, Completer<String>>{};
  int _seq = 0;

  Stream<String> get logs => _logStream.stream;
  bool get isReady => _ready;

  Future<void> ensureReady() async {
    if (_ready) return;
    if (_readyCompleter != null) return _readyCompleter!.future;
    final completer = Completer<void>();
    _readyCompleter = completer;

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel('LinBridge', onMessageReceived: _handleBridgeMessage)
      ..setNavigationDelegate(NavigationDelegate(
        onPageFinished: (url) => debugPrint('[LinRuntime] page finished'),
        onWebResourceError: (error) {
          if (error.isForMainFrame == true) {
            debugPrint('[LinRuntime] web error: ${error.description}');
            _fail(StateError('WebView 加载失败: ${error.description}'));
          }
        },
      ));
    await controller.loadFlutterAsset('assets/lin/runtime.html');
    _controller = controller;

    return completer.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        _fail(StateError('运行时初始化超时（20s）：未收到 ready'));
        throw TimeoutException('LinRuntime 初始化超时');
      },
    );
  }

  void _fail(Object error) {
    final c = _readyCompleter;
    if (c != null && !c.isCompleted) {
      c.completeError(error is Exception ? error : StateError(error.toString()));
    }
  }

  Future<void> _handleBridgeMessage(JavaScriptMessage message) async {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(message.message) as Map<String, dynamic>;
    } catch (_) {
      debugPrint('[LinRuntime] bad payload');
      return;
    }
    final kind = data['kind']?.toString() ?? '';

    switch (kind) {
      case 'ready':
        _ready = true;
        final c = _readyCompleter;
        if (c != null && !c.isCompleted) c.complete();
        debugPrint('[LinRuntime] ready');
        return;
      case 'log':
        final text = data['text']?.toString() ?? '';
        if (text.isNotEmpty) {
          debugPrint('[LinScript] $text');
          if (!_logStream.isClosed) _logStream.add(text);
        }
        return;
      case 'result':
        final callId = data['callId']?.toString() ?? '';
        final payload = data['payload']?.toString() ?? '';
        final waiter = _callWaiters.remove(callId);
        if (waiter != null && !waiter.isCompleted) waiter.complete(payload);
        return;
      case 'cancel':
        return;
    }

    // 其余为桥调用（http / md5 / aes / rsa）
    final reqId = data['reqId']?.toString();
    if (reqId == null || reqId.isEmpty) return;
    try {
      final result = await _handleBridgeCall(kind, data['args']);
      await _controller?.runJavaScript(
        '__linBridgeResolve(${jsonEncode(reqId)}, ${jsonEncode(result)})',
      );
    } catch (e) {
      await _controller?.runJavaScript(
        '__linBridgeReject(${jsonEncode(reqId)}, ${jsonEncode(e.toString())})',
      );
    }
  }

  Future<String> _handleBridgeCall(String kind, Object? args) async {
    switch (kind) {
      case 'http':
        return _bridgeHttp(args?.toString() ?? '{}');
      case 'md5':
      case 'aesEncrypt':
      case 'rsaEncrypt':
        throw UnimplementedError('$kind 尚未在 Android 运行时实现（需要时引 crypto 包或走 Rust 服务）');
      default:
        throw UnsupportedError('未知桥方法: $kind');
    }
  }

  Future<String> _bridgeHttp(String payloadJson) async {
    final payload = jsonDecode(payloadJson) as Map<String, dynamic>;
    final url = payload['url']?.toString() ?? '';
    final method = (payload['method']?.toString() ?? 'GET').toUpperCase();
    final timeoutMs = (payload['timeout'] is num) ? (payload['timeout'] as num).toInt() : 60000;
    final headers = <String, String>{};
    final rawHeaders = payload['headers'];
    if (rawHeaders is Map) {
      rawHeaders.forEach((k, v) => headers[k.toString()] = v.toString());
    }

    final client = HttpClient()..connectionTimeout = Duration(milliseconds: timeoutMs);
    try {
      final uri = Uri.parse(url);
      final req = await client.openUrl(method, uri).timeout(Duration(milliseconds: timeoutMs));
      headers.forEach((k, v) {
        try {
          req.headers.set(k, v);
        } catch (_) {}
      });
      final body = payload['body'];
      if (body != null) {
        final text = body is String ? body : jsonEncode(body);
        final bytes = utf8.encode(text);
        req.headers.contentLength = bytes.length;
        req.add(bytes);
      }
      final resp = await req.close().timeout(Duration(milliseconds: timeoutMs));
      final respBytes = await resp.fold<List<int>>(<int>[], (p, e) => p..addAll(e));
      final respHeaders = <String, String>{};
      resp.headers.forEach((name, values) => respHeaders[name] = values.join(', '));
      return jsonEncode({
        'statusCode': resp.statusCode,
        'statusMessage': resp.reasonPhrase ?? '',
        'headers': respHeaders,
        'bytes': respBytes.length,
        'body': utf8.decode(respBytes, allowMalformed: true),
      });
    } finally {
      client.close(force: true);
    }
  }

  /// 通过 callId 等待 JS 回传结果
  Future<Map<String, dynamic>> _call(String jsCall) async {
    await ensureReady();
    final callId = 'c${++_seq}';
    final completer = Completer<String>();
    _callWaiters[callId] = completer;
    await _controller!.runJavaScript(jsCall.replaceFirst('__CALLID__', jsonEncode(callId)));
    final payload = await completer.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        _callWaiters.remove(callId);
        throw TimeoutException('JS 调用超时: $jsCall');
      },
    );
    try {
      final obj = jsonDecode(payload);
      if (obj is Map) return Map<String, dynamic>.from(obj);
    } catch (_) {}
    return {'ok': false, 'error': 'non-json payload: $payload'};
  }

  Future<Map<String, dynamic>> loadScript(String id, String script, {Map<String, String>? info}) {
    final infoJson = jsonEncode(info ?? const <String, String>{});
    return _call(
      '__linLoadScript(${jsonEncode(id)}, ${jsonEncode(script)}, ${jsonEncode(infoJson)}, __CALLID__)',
    );
  }

  Future<Map<String, dynamic>> init(String id) =>
      _call('__linInit(${jsonEncode(id)}, __CALLID__)');

  Future<Map<String, dynamic>> dispatch(String id, Map<String, dynamic> msg) =>
      _call('__linDispatch(${jsonEncode(id)}, ${jsonEncode(jsonEncode(msg))}, __CALLID__)');

  Future<void> dispose() async {
    _controller = null;
    _ready = false;
    _readyCompleter = null;
    _callWaiters.clear();
    _bridgePending.clear();
    await _logStream.close();
  }
}
