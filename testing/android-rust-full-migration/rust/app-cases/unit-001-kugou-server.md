# Ground Truth — kugou_api_server (unit-001)

记录时间：2026-11-19。原程序 = 现有 Rust lib（kugou_server）+ 其 Dart 调用契约。
等价标准（ADR-003）：逐字节一致。

## FFI 契约 (src/lib.rs)
- `start_server(port: i32, data_dir: *const c_char) -> i32`：port=0 随机端口，返回实际端口，0=失败
- `stop_server()` / `is_server_running() -> i32`(0/1) / `get_server_port() -> i32`
- JNI: `Java_com_md3music_premium_KugouApiService_nativeStartNode(...)`（Android only）

## HTTP 路由（server.rs 注册，12 条）
- /user/cloud/upload, /album/dycover/media, /audio/proxy, /login/qr/check, /login/wx/check,
  /login/qq/qr/check, /accompaniment/align, /register/dev, /route, /audio/match, /playlist/add, /other

## 逐字节等价断言（tests/smoke.rs，直接对照 JS 行为）
- rsa_keys_parse: RSA 加密结果长度恰好 256 字节（回归：单行长 base64 panic）
- simulate_rsa_key_parses: simulate 生成非空 edt/sid
- blacklist_items_build: `build_items` 输出 JSON 字段顺序与 JS JSON.stringify 一致：
  song→k 小写hash、v=`{"n":名,"m":mixsongid,"t":秒}`；singer→k=singerid、v 无 m；items 参数原样透传
- userid_overflow / userid_parse_lint: 用户 ID 解析边界

## 如何复现（ground truth 来源）
```sh
cd testing/android-host/md3Music/kugou_api_server/rust
cargo test  # 所有逐字节断言必须 N/N
```
