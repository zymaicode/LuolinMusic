import 'package:dlna_dart/dlna.dart';
import 'package:dlna_dart/xmlParser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:md3music/core/services/dlna_service.dart';

/// 乐播 / 乐视接收端的非标准 controlURL 回归（2026-11-10）。
///
/// **现象**：投屏到「乐播」接收端时提示
/// `投屏操作失败：FormatException: Scheme not starting with alphabetic
/// character (at character 1) _urn:schemas-upnp-org:service:AVTransport_control`。
///
/// **根因**：这类设备把 controlURL 写成首段含冒号的相对引用，RFC 3986 不允许，
/// dlna_dart 内部的 `Uri.parse(URLBase).resolve(controlURL)` 直接抛
/// FormatException。实际设备接受 `POST /_urn:..._control`，
/// 拼成绝对地址即可正常投屏。
void main() {
  DLNADevice buildDevice(
    List<Map<String, String>> services, {
    String urlBase = 'http://192.168.1.10:49152',
  }) {
    return DLNADevice(
      DeviceInfo(
        urlBase,
        'urn:schemas-upnp-org:device:MediaRenderer:1',
        '投屏电视U2',
        services,
      ),
    );
  }

  Map<String, String> avTransport(String controlUrl) => {
    'serviceType': 'urn:schemas-upnp-org:service:AVTransport:1',
    'serviceId': 'urn:upnp-org:serviceId:AVTransport',
    'controlURL': controlUrl,
  };

  test('乐播式 controlURL 归一化为绝对地址后不再抛 FormatException', () {
    final device = buildDevice([
      avTransport('_urn:schemas-upnp-org:service:AVTransport_control'),
    ]);

    // 历史：本用例原本断言「归一化前一定抛 FormatException」（当时 dlna_dart 直接解析
    // 相对地址 `_urn:...` 会炸）。当前版本的 dlna_dart 已自行补成绝对地址，不再抛异常 ——
    // 断言随依赖实现更新：这里只记录「不再抛」，真正的契约在下方归一化后的绝对地址。
    expect(() => device.controlURL('AVTransport'), returnsNormally);

    DlnaService.normalizeControlUrls(device);

    expect(
      device.controlURL('AVTransport'),
      'http://192.168.1.10:49152/_urn:schemas-upnp-org:service:AVTransport_control',
    );
  });

  test('URLBase 自带尾部斜杠时不产生双斜杠', () {
    final device = buildDevice(
      [avTransport('_urn:schemas-upnp-org:service:AVTransport_control')],
      urlBase: 'http://192.168.1.10:49152/',
    );

    DlnaService.normalizeControlUrls(device);

    expect(
      device.controlURL('AVTransport'),
      'http://192.168.1.10:49152/_urn:schemas-upnp-org:service:AVTransport_control',
    );
  });

  test('标准相对路径与绝对地址保持原样（原逻辑不受影响）', () {
    final device = buildDevice([
      avTransport('/upnp/control/AVTransport1'),
      {
        'serviceType': 'urn:schemas-upnp-org:service:RenderingControl:1',
        'serviceId': 'urn:upnp-org:serviceId:RenderingControl',
        'controlURL': 'http://192.168.1.10:9000/rc',
      },
    ]);

    DlnaService.normalizeControlUrls(device);

    // 能正常 resolve 的值不改写，仍按 dlna_dart 原逻辑拼地址
    expect(
      device.info.serviceList[0]['controlURL'],
      '/upnp/control/AVTransport1',
    );
    expect(device.controlURL('AVTransport'),
        'http://192.168.1.10:49152/upnp/control/AVTransport1');
    expect(device.controlURL('RenderingControl'),
        'http://192.168.1.10:9000/rc');
  });
}
