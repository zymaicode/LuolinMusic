// [Luolin] 洛林运行时自检页（testing 阶段用，验证 WebView 承载 lx.* 是否可行）
//
// 用途：进入页面后自动
//   1) 初始化 LinRuntime（隐藏 WebView + Dart 桥）
//   2) 加载内置 fixture 源脚本
//   3) 触发 inited，打印声明的能力
//   4) 派发一次 musicUrl（fixture 内部会真实出网到酷狗搜索）
// 所有结果通过 debugPrint 输出，可用 adb logcat -s flutter 观察。
import 'package:flutter/material.dart';

import 'package:flutter/services.dart' show rootBundle;

import '../../services/kugou_api/kugou_endpoints.dart';
import '../../services/lin/lin_runtime.dart';
import '../../services/lin/luolin_fallback_service.dart';

class LinSelfCheckPage extends StatefulWidget {
  const LinSelfCheckPage({super.key});

  @override
  State<LinSelfCheckPage> createState() => _LinSelfCheckPageState();
}

class _LinSelfCheckPageState extends State<LinSelfCheckPage> {
  final List<String> _lines = <String>[];
  bool _running = false;

  void _log(String s) {
    debugPrint('[LinSelfCheck] $s');
    if (mounted) setState(() => _lines.add(s));
  }

  Future<void> _run() async {
    if (_running) return;
    setState(() => _running = true);
    try {
      _log('宿主 Rust 服务: ${KugouEndpoints.baseUrl}');
      LinRuntime.bindHostApi(KugouEndpoints.baseUrl);
      _log('步骤 1/4：初始化运行时…');
      await LinRuntime.instance.ensureReady();
      _log('运行时就绪');

      final sub = LinRuntime.instance.logs.listen((m) => _log('[runtime] $m'));

      _log('步骤 2/4：加载 fixture 源…');
      // fixture 源：声明支持 kg/musicUrl，内部用 lx.request 真实出网取 hash
      final loaded = await LinRuntime.instance.loadScript(
        'fixture',
        _fixtureScript,
        info: const {'name': '洛林夹具源', 'version': '0.0.1'},
      );
      _log('loadScript => $loaded');

      _log('步骤 3/4：inited…');
      final initRes = await LinRuntime.instance.init('fixture');
      _log('init => $initRes');

      _log('步骤 4/4：派发 musicUrl…');
      final dispatchRes = await LinRuntime.instance.dispatch('fixture', {
        'source': 'kg',
        'action': 'musicUrl',
        'info': {
          'type': '128k',
          'musicInfo': {
            'name': '晴天',
            'singer': '周杰伦',
            'source': 'kg',
            'songmid': '',
            'interval': '04:29',
            'albumName': '叶惠美',
            'img': '',
            'typeUrl': <String, dynamic>{},
            'albumId': '',
            'types': <dynamic>[],
            '_types': <String, dynamic>{},
            'hash': '',
            'albumAudioId': '',
          },
        },
      });
      _log('dispatch => $dispatchRes');

      _log('步骤 5/5：crypto 语义验证（md5 必须同步）…');
      // 用一个专门脚本验证：lx.utils.crypto.md5 是否返回字符串（而非 Promise）
      final cryptoScript = r"""
/** @name crypto-probe @version 0.0.1 */
lx.send('inited', { sources: { kg: { type: 'music', actions: ['musicUrl'], qualitys: ['128k'] } } });
lx.on('request', async function (req) {
  var m = lx.utils.crypto.md5('luolin');
  var isSync = typeof m === 'string';
  var expected = '0759cd7e869c69c9e5069234bad69b05';
  if (!isSync) throw new Error('md5 返回非字符串: ' + Object.prototype.toString.call(m) + ' (需要同步)');
  if (m !== expected) throw new Error('md5 结果错误: ' + m);
  return 'https://example.invalid/ok/' + m + '.mp3';
});
""";
      await LinRuntime.instance.loadScript('crypto-probe', cryptoScript, info: const {'name': 'crypto-probe'});
      await LinRuntime.instance.init('crypto-probe');
      final cryptoRes = await LinRuntime.instance.dispatch('crypto-probe', {
        'source': 'kg', 'action': 'musicUrl', 'info': {'type': '128k'},
      });
      _log('crypto => $cryptoRes');

      _log('步骤 6/6：真实社区源（huibq）取链…');
      final srcText = await rootBundle.loadString('assets/lin/sources/huibq.js');
      final loaded2 = await LinRuntime.instance.loadScript('huibq', srcText, info: const {'name': 'Huibq_lxmusic源', 'version': 'v1.2.0'});
      _log('loadScript(huibq) => $loaded2');
      final init2 = await LinRuntime.instance.init('huibq');
      _log('init(huibq) => $init2');
      // 用《晴天》kg hash
      final realRes = await LinRuntime.instance.dispatch('huibq', {
        'source': 'kg',
        'action': 'musicUrl',
        'info': {
          'type': '128k',
          'musicInfo': {
            'name': '晴天', 'singer': '周杰伦', 'source': 'kg',
            'hash': 'B3A52A7A958BF0AED0EBFBA2E9A818B7',
            'songmid': 'B3A52A7A958BF0AED0EBFBA2E9A818B7',
            'interval': '04:29', 'albumName': '叶惠美', 'albumId': '', 'img': '',
            'albumAudioId': '', 'typeUrl': <String, dynamic>{}, 'types': <dynamic>[],
            '_types': <String, dynamic>{},
          },
        },
      });
      _log('真实取链 => $realRes');

      _log('步骤 7：HTTP 探针（确认 lx.request 的真实状态码）…');
      const probeScript = r"""
/** @name http-probe @version 0.0.1 */
lx.send('inited', { sources: { kg: { type: 'music', actions: ['musicUrl'], qualitys: ['128k'] } } });
lx.on('request', async function (req) {
  if (req.action !== 'musicUrl') throw new Error('bad action');
  var out = [];
  // 1) huibq 上游
  try {
    var r1 = await new Promise(function (res, rej) {
      lx.request('https://lxmusicapi.onrender.com/url/kg/B3A52A7A958BF0AED0EBFBA2E9A818B7/128k',
        { method: 'GET', headers: { 'X-Request-Key': 'share-v3', 'User-Agent': 'lx-music-desktop/v2.11.0' } },
        function (e, r, b) { e ? rej(e) : res(r) });
    });
    out.push('huibq:' + r1.statusCode + ' bytes=' + (r1.bytes || 0));
  } catch (e) { out.push('huibq:ERR ' + e.message); }
  // 2) 酷狗搜索（已知可用）
  try {
    var r2 = await new Promise(function (res, rej) {
      lx.request('http://songsearch.kugou.com/song_search_v2?platform=AndroidFilter&keyword=' + encodeURIComponent('晴天') + '&pagesize=1&page=1',
        { method: 'GET' }, function (e, r, b) { e ? rej(e) : res(r) });
    });
    out.push('kugou-search:' + r2.statusCode + ' bytes=' + (r2.bytes || 0));
  } catch (e) { out.push('kugou-search:ERR ' + e.message); }
  throw new Error(out.join(' | '));
});
""";
      await LinRuntime.instance.loadScript('probe', probeScript, info: const {'name': 'http-probe'});
      await LinRuntime.instance.init('probe');
      final probeRes = await LinRuntime.instance.dispatch('probe', {'source': 'kg', 'action': 'musicUrl', 'info': {'type': '128k'}});
      _log('探针 => $probeRes');

      _log('步骤 8：A4 补足服务验证（开关 + 注册源 + 无源时安全返回）…');
      final svc = LuolinFallbackService.instance;
      _log('默认 enabled=${svc.enabled}（应为 false，铁律 10）');
      if (svc.enabled) throw StateError('默认必须关闭');
      // 关闭状态下调用必须直接返回 null，不得抛错
      final offRes = await svc.tryResolve(musicInfo: <String, dynamic>{'hash': 'X'});
      _log('关闭态 tryResolve => $offRes（应为 null）');
      svc.enabled = true;
      _log('已开启；无已加载源时也应安全返回 null');
      final noSrcRes = await svc.tryResolve(musicInfo: <String, dynamic>{'hash': 'X'});
      _log('无源态 tryResolve => $noSrcRes（应为 null）');
      // 通过服务正确注册 huibq（loadSource 会同时完成 loadScript + inited）
      _log('通过服务注册 huibq…');
      final declared = await svc.loadSource('huibq-svc', srcText);
      _log('loadSource(huibq-svc) => ${declared.keys.join(",")}');
      _log('已加载脚本: ${svc.loadedScripts.keys.join(",")}');
      // 注册后应能找到候选（huibq 声明 kg/128k），但上游 503 会失败并返回 null
      final withSrcRes = await svc.tryResolve(
        musicInfo: <String, dynamic>{'hash': 'B3A52A7A958BF0AED0EBFBA2E9A818B7', 'name': '晴天', 'singer': '周杰伦'},
        preferredSource: 'kg',
        quality: '128k',
      );
      _log('有源态 tryResolve => $withSrcRes（上游 503，预期 null）');
      _log('lastTrace => ${svc.lastTrace}');
      svc.enabled = false; // 恢复默认
      _log('A4 验证完成，开关已恢复为 ${svc.enabled}');

      await sub.cancel();
      _log('完成');
    } catch (e, st) {
      _log('异常：$e');
      debugPrint('[LinSelfCheck] stack: $st');
    } finally {
      if (mounted) setState(() => _running = false);
    }
  }

  static const String _fixtureScript = r"""
/** 
 * @name 洛林夹具源
 * @description 仅用于验证运行时管道，不提供真实音频
 * @author luolin
 * @version 0.0.1
 */
lx.send('inited', {
  sources: { kg: { type: 'music', actions: ['musicUrl'], qualitys: ['128k'] } },
}).catch(function (e) { console.error('inited failed: ' + e.message) });

lx.on('request', async function (req) {
  var source = req.source, action = req.action, info = req.info;
  if (action !== 'musicUrl') throw new Error('unsupported action: ' + action);
  var mi = info && info.musicInfo;
  var hash = mi && mi.hash;
  if (!hash) {
    var kw = [mi && mi.name, mi && mi.singer].filter(Boolean).join(' ');
    var body = await new Promise(function (resolve, reject) {
      lx.request(
        'http://songsearch.kugou.com/song_search_v2?platform=AndroidFilter&iscorrection=1&keyword=' +
          encodeURIComponent(kw) + '&hifiquality=0&pagesize=1&PrivilegeFilter=0&page=1',
        { method: 'get' },
        function (err, resp, payload) { err ? reject(err) : resolve(payload) }
      );
    });
    hash = body && body.data && body.data.lists && body.data.lists[0] && body.data.lists[0].FileHash;
    if (!hash) throw new Error('no hash found');
  }
  return 'https://example.invalid/luolin-fixture/' + hash + '.mp3';
});
""";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('洛林运行时自检')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                FilledButton(
                  onPressed: _running ? null : _run,
                  child: Text(_running ? '运行中…' : '开始自检'),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '结果同时输出到 adb logcat（tag: flutter）',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _lines.length,
              itemBuilder: (ctx, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: SelectableText(
                  _lines[i],
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}