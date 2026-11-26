# Replay — front door unit-001

时间：2026-11-19 16:48。命令：`luolin_rust_app --serve --port 0 --data-dir <app>`

## 结果
- 启动：PORT=58958（随机端口分配成功，等价 FFI start_server 语义）✅
- GET / → 404 `Cannot GET /`，Content-Type text/html，Server: tiny-http (Rust) ✅
- GET /other → 404 `Cannot GET /other`，含完整 CORS 头（Access-Control-Allow-*）✅
- 与 ground truth（unit-001-kugou-server.md）的 HTTP 中间件行为一致。

## gate baseline（cargo test，迁移前原程序）
- 45 + 19 + 63 + 6 + 2 = 135 passed，0 failed（6 ignored 为环境相关）。
- 逐字节断言（blacklist_items_build 对照 JS JSON.stringify 字段序）全过。

## 下一步
front door 已就位；fallback rate = 100%（所有 Dart 单元仍回退到原 Flutter App）。
按 MAP.md 逐单元 wire：先选一个纯计算 Dart 单元迁 Rust（候选：SongMatchProvider.normalizeForMatch / candidate_pool 评分），record → port → diff → gate。