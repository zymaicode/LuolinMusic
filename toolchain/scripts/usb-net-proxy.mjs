// 洛林调试用：USB 数据线给手机供网的 HTTP/HTTPS 代理
//
// 场景：手机无 WiFi/流量，需要验证网络相关功能。
// 链路：手机 (127.0.0.1:18080) --adb reverse--> 电脑 (127.0.0.1:18080) --> 互联网
//
// 支持：
//   · HTTP  绝对 URL（GET/POST 转发）
//   · HTTPS 通过 CONNECT 隧道
// 仅用于本地调试，不对外监听（默认绑 127.0.0.1）。

import http from 'node:http'
import net from 'node:net'
import { URL } from "node:url"

const PORT = Number(process.env.LUOLIN_PROXY_PORT || 18080)
const HOST = '127.0.0.1'

const server = http.createServer((req, res) => {
  let target;
  try {
    target = new URL(req.url);
  } catch {
    res.writeHead(400); return res.end('bad url');
  }
  if (target.protocol !== 'http:') {
    res.writeHead(400); return res.end('only http absolute-form here; use CONNECT for https');
  }

  const opts = {
    host: target.hostname,
    port: target.port || 80,
    method: req.method,
    path: target.pathname + target.search,
    headers: { ...req.headers, host: target.host },
  };

  const up = http.request(opts, (upRes) => {
    res.writeHead(upRes.statusCode || 502, upRes.headers);
    upRes.pipe(res);
  });
  up.on('error', (e) => {
    try { res.writeHead(502); res.end('proxy error: ' + e.message); } catch {}
  });
  req.pipe(up);
});

// HTTPS 走 CONNECT 隧道（明文隧道，代理侧不解密）
server.on('connect', (req, clientSocket, head) => {
  const [host, portStr] = String(req.url).split(':');
  const port = Number(portStr) || 443;
  const upSocket = net.connect(port, host, () => {
    clientSocket.write('HTTP/1.1 200 Connection Established\r\n\r\n');
    upSocket.write(head);
    upSocket.pipe(clientSocket);
    clientSocket.pipe(upSocket);
  });
  upSocket.on('error', () => { try { clientSocket.end(); } catch {} });
  clientSocket.on('error', () => { try { upSocket.end(); } catch {} });
});

server.listen(PORT, HOST, () => {
  console.log('[proxy] listening on http://' + HOST + ':' + PORT);
});
