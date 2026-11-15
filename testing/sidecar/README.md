# 洛林 sidecar（测试区验证版）

> 状态：**HTTP 契约已跑通**（2026-11-15）。尚未进入 `main-code/`。
> 定位：把 `lx-adapter` 包成本地服务，供 EchoMusic 插件（`audioSource` 的 `final-fallback`）调用。
> 好处：**不改宿主主代码**，符合可逆原则（铁律 10）。

## 运行
```bash
cd testing/sidecar
node --import ../lx-adapter/register.mjs server.mjs
# 环境变量：LUOLIN_PORT（默认 17321）、LUOLIN_TOKEN（默认随机生成并在启动日志打印）
```
启动日志：`SIDECAR_READY {"host":"127.0.0.1","port":17321,"token":"...","sources":4}`

## 接口（契约见 TRD §4）
| 方法 | 路径 | 鉴权 | 说明 |
|---|---|---|---|
| GET | `/health` | 否 | 服务状态 + 已加载源（不含敏感信息） |
| GET | `/sources` | 是 | 源清单与启用状态 |
| GET | `/health/sources` | 是 | 健康度快照（ok/fail/熔断） |
| POST | `/lx/search` | 是 | `{source, keyword, page, limit}` → `{total, list}` |
| POST | `/lx/url` | 是 | `{platform, quality, musicInfo, expectedDurationSec}` → `{ok, url, provider, probe}` |

鉴权：请求头 `x-luolin-token: <token>`；除 `/health` 外一律 401。
监听：**仅 127.0.0.1**（绝不 0.0.0.0）。

## 冒烟验证（真实输出）
```bash
node --import ../lx-adapter/register.mjs client-smoke.mjs
```
```
boot: SIDECAR_READY {..."sources":4}
health: {..."sources":[huibq/cached, changqing/cached, sixyin/cached, ikun/cached]}
auth check (no token): HTTP 401
search: total=6321 first=晴天 / 周杰伦
url: provider=builtin:huibq quality=128k duration=270s bitrate=128 ms=2518
url reachable: HTTP 206 content-type=audio/mpeg
```

## 错误码
统一使用 TRD §5 的分类：`NET / AUTH / RISK / RATE / SRV / GONE / RIGHT`。

## 未做
- 限流（设备级令牌桶）
- 请求审计日志
- 与 EchoMusic 插件的实际对接