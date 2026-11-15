# 20261115 Crypto 桥：方案对比与最终选择

## 问题
上游 `lx.utils.crypto.md5(str)` 是**同步**返回字符串，但 Android 侧跨进程（WebView → Dart → Rust）
只能异步。大量源脚本这样用：
```js
const sign = lx.utils.crypto.md5(salt + params + salt)  // 期望字符串
```
若返回 Promise，会得到 `[object Promise]` 拼进 URL → 签名错 → 取链失败（且**静默**）。

## 三个方案
| 方案 | 做法 | 判定 |
|---|---|---|
| A | 要求源脚本改 `await` | ❌ 现实不可行（存量脚本不会改） |
| B | Dart 预计算常用 md5 塞进 JS 同步表 | ❌ 只能覆盖已知输入 |
| **C** | **纯 JS 实现 md5，本地同步** | ✅ **采纳** |

## 最终架构（按运算特征分流）
| 操作 | 实现 | 理由 |
|---|---|---|
| `md5` | **纯 JS**（`lin-md5.js`，RFC 1321） | 同步语义必须对齐；60 行足够 |
| `sha1` / `base64` | 纯 JS 或 Rust | 同上（当前 md5 已覆盖绝大多数） |
| `aesEncrypt` / `rsaEncrypt` | **Rust 桥**（`/lin/crypto`） | 运算重、使用频率低，异步可接受 |

## 验证（Node，真实执行）
```
$ cd testing/lin-android && node verify-md5.mjs
PASS md5("")                    PASS md5(len=56)   ← padding 边界
PASS md5("abc")                 PASS md5(len=63)
PASS md5("洛林音乐")             PASS md5(len=64)
PASS md5("晴天 周杰伦")          PASS md5(len=65)
PASS md5(len=55)                PASS md5(len=100000)
PASS 签名拼接
RESULT: pass=17 fail=0
```

## 验证（真机，真实日志）
```
[LinSelfCheck] 步骤 5/5：crypto 语义验证（md5 必须同步）…
[LinSelfCheck] crypto => {ok: true, result: {..., url: ".../ok/0759cd7e869c69c9e5069234bad69b05.mp3"}}
```
脚本内断言 `typeof m === 'string'` 通过 → **同步语义成立**。

## Rust 桥端点（供 aes/rsa 用）
`POST /lin/crypto` — 新增模块 `modules/lin_crypto.rs`

| op | 参数 | 说明 |
|---|---|---|
| md5 | data | UTF-8 字符串 |
| sha1 | data | UTF-8 字符串 |
| base64_encode / decode | data | — |
| aes_encrypt / decrypt | data(key,iv 均 base64) | CBC，key 16/24/32 字节 |
| rsa_encrypt | data(base64) + key(PEM) | raw PKCS#1 |

约束：输入上限 256KB；纯计算不落盘不联网；失败返回 `{ok:false,error}` 不 panic。

## 踩坑：JSON body 不平铺
`server.rs:999-1003` 的 `build_query` 把 JSON body 放在 `query["body"]` 下：
```rust
if !body_is_buffer {
    if let Some(bv) = body_value {
        query.insert("body".to_string(), bv.clone());
    }
}
```
所以模块里取参数必须**先查顶层（querystring）再查 body**：
```rust
fn text_param(q: &Value, key: &str) -> String {
    if let Some(s) = q.get(key).and_then(|v| v.as_str()) { return s.to_string(); }
    q.get("body").and_then(|b| b.get(key)).and_then(|v| v.as_str())...
}
```
否则始终拿到 `missing op`。

## 踩坑：Windows 下 NDK 的 clang 是 .cmd
- 直接调 `aarch64-linux-android24-clang`（无扩展名）→ `os error 193 不是有效的 Win32 应用程序`
- 必须用 `.cmd`；同时 `ring` 等 crate 需要 `llvm-ar`：
```
$env:CC = '<ndk>/.../aarch64-linux-android24-clang.cmd'
$env:AR = '<ndk>/.../llvm-ar.exe'
$env:CARGO_TARGET_AARCH64_LINUX_ANDROID_LINKER = <同上 clang.cmd>
$env:CARGO_TARGET_AARCH64_LINUX_ANDROID_AR     = <llvm-ar.exe>
```
脚本：`toolchain/scripts/build-rust-android.ps1`
