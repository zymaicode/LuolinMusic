//! [Luolin] 洛林加密桥 → /lin/crypto
//!
//! 目的：Android 端落雪源脚本需要 lx.utils.crypto（md5 / aesEncrypt / rsaEncrypt），
//! 但 WebView 里没有这些能力。宿主的 Rust 服务（libkugou_server.so）已内置完整实现，
//! 这里把它们暴露成一个本地 HTTP 端点，由 Dart 桥转发给 JS 运行时。
//!
//! 参数（query 或 JSON body 均可）：
//!   op    = md5 | aes_encrypt | aes_decrypt | rsa_encrypt | sha1 | base64_encode | base64_decode
//!   data  = 载荷。md5/sha1/base64_* 按 UTF-8 字符串处理；
//!           aes/rsa 按 **base64 编码的二进制** 处理，结果同样 base64 返回。
//!   key   = aes 密钥（base64）；rsa 时为 PEM 文本
//!   iv    = aes 初始向量（base64）
//!   mode  = aes 模式，当前仅支持 cbc（默认）
//!
//! 设计约束：
//!   - 只做纯计算，不落盘、不联网、不记日志，避免把用户密钥留在服务器侧
//!   - 输入长度上限 256KB，防止被当作内存炸弹
//!   - 失败一律返回 { ok: false, error }，不 panic

use crate::crypto::{aes_cbc_decrypt, aes_cbc_encrypt, base64_decode, base64_encode,
                     md5_hex, rsa_raw_encrypt, sha1_hex_str};
use crate::modules::Ctx;
use crate::request::{BodyValue, ModuleResponse};
use serde_json::{json, Value};

const MAX_INPUT_BYTES: usize = 256 * 1024;

/// 取参数：优先顶层（querystring），其次 body（JSON POST）。
/// 说明：server.rs 的 build_query 把 JSON body 放在 query["body"] 下，
/// 不会平铺到顶层，所以两处都要查。
fn text_param(q: &Value, key: &str) -> String {
    if let Some(s) = q.get(key).and_then(|v| v.as_str()) {
        return s.to_string();
    }
    q.get("body")
        .and_then(|b| b.get(key))
        .and_then(|v| v.as_str())
        .map(|s| s.to_string())
        .unwrap_or_default()
}

fn ok_json(v: Value) -> Result<ModuleResponse, ModuleResponse> {
    Ok(ModuleResponse {
        status: 200,
        body: BodyValue::Json(v),
        cookie: Vec::new(),
        headers: Default::default(),
    })
}

fn err_json(msg: &str) -> Result<ModuleResponse, ModuleResponse> {
    ok_json(json!({ "ok": false, "error": msg }))
}

pub fn handle(q: &Value, _ctx: &Ctx) -> Result<ModuleResponse, ModuleResponse> {
    let op = text_param(q, "op");
    let data = text_param(q, "data");

    if op.is_empty() {
        return err_json("missing op");
    }
    if data.len() > MAX_INPUT_BYTES {
        return err_json("input too large");
    }

    match op.as_str() {
        "md5" => ok_json(json!({ "ok": true, "result": md5_hex(data.as_bytes()) })),

        "sha1" => ok_json(json!({ "ok": true, "result": sha1_hex_str(&data) })),

        "base64_encode" => ok_json(json!({
            "ok": true,
            "result": base64_encode(data.as_bytes()),
        })),

        "base64_decode" => {
            let bytes = base64_decode(&data);
            match String::from_utf8(bytes) {
                Ok(s) => ok_json(json!({ "ok": true, "result": s })),
                // 非 UTF-8 时回 base64，让调用方自行决定
                Err(e) => ok_json(json!({
                    "ok": true,
                    "result": base64_encode(e.as_bytes()),
                    "binary": true,
                })),
            }
        }

        "aes_encrypt" => {
            let key = base64_decode(&text_param(q, "key"));
            let iv = base64_decode(&text_param(q, "iv"));
            if key.is_empty() || iv.is_empty() {
                return err_json("aes requires base64 key and iv");
            }
            if key.len() != 16 && key.len() != 24 && key.len() != 32 {
                return err_json("invalid aes key length (need 16/24/32 bytes)");
            }
            if iv.len() != 16 {
                return err_json("invalid aes iv length (need 16 bytes)");
            }
            let plain = base64_decode(&data);
            let out = aes_cbc_encrypt(&key, &iv, &plain);
            ok_json(json!({ "ok": true, "result": base64_encode(&out) }))
        }

        "aes_decrypt" => {
            let key = base64_decode(&text_param(q, "key"));
            let iv = base64_decode(&text_param(q, "iv"));
            if key.is_empty() || iv.is_empty() {
                return err_json("aes requires base64 key and iv");
            }
            let cipher = base64_decode(&data);
            match std::panic::catch_unwind(|| aes_cbc_decrypt(&key, &iv, &cipher)) {
                Ok(out) => ok_json(json!({ "ok": true, "result": base64_encode(&out) })),
                Err(_) => err_json("aes decrypt failed"),
            }
        }

        "rsa_encrypt" => {
            let pem = text_param(q, "key");
            if pem.is_empty() {
                return err_json("rsa requires pem key");
            }
            let plain = base64_decode(&data);
            match std::panic::catch_unwind(|| rsa_raw_encrypt(&pem, &plain)) {
                Ok(out) => ok_json(json!({ "ok": true, "result": base64_encode(&out) })),
                Err(_) => err_json("rsa encrypt failed"),
            }
        }

        other => err_json(&format!("unsupported op: {other}")),
    }
}