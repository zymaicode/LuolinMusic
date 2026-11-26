//! luolin_core — Rust core 的 JNI 导出层（ADR-007）。
//! Kotlin 原生 View 经 JNI 调用已迁单元；桌面用 C FFI 验证等价。

// —— 纯 Rust 调用（Kotlin JNI 与 C FFI 都转调这里）——
pub fn native_normalize(raw: &str) -> String { song_match_port::normalize_for_match(raw) }
pub fn native_quality_label(q: &str) -> String { format_port::local_quality_label(Some(q)).unwrap_or_default() }
pub fn native_file_size(bytes: i64) -> String { format_port::format_file_size(bytes) }
pub fn native_similarity(a: &str, b: &str) -> String {
    song_match_port::dart_double_to_string(song_match_port::bigram_similarity(a, b))
}
pub fn native_variant(title: &str) -> String { candidate_pool_port::variant_of(title) }
pub fn native_quality_rank(q: &str) -> i32 { candidate_pool_port::quality_rank(Some(q)) }
pub fn native_probe(status: i32, ct: &str) -> String {
    format!("{:?}", probe_classify_port::classify(status, ct))
}
pub fn native_lyric_pos(pos: i64, off: i64) -> i64 { lyric_timeline_port::display_position(pos, off) }
pub fn native_pick_best(lt:&str, la:&str, ld:i64, ch:&str, ct:&str, ca:&str, cd:i64) -> i32 {
    let cs=[pick_best_port::Candidate{hash:ch.into(),title:ct.into(),artist:ca.into(),dur_sec:cd}];
    pick_best_port::pick_best(lt, la, ld, &cs)
}

// —— C FFI（桌面验证用，逐字节对照 JNI）——
use std::ffi::{CStr, CString};
use std::os::raw::c_char;

#[no_mangle] pub extern "C" fn lc_normalize(raw:*const c_char)->*mut c_char {
    let s = if raw.is_null(){String::new()}else{unsafe{CStr::from_ptr(raw)}.to_string_lossy().into_owned()};
    CString::new(native_normalize(&s)).unwrap().into_raw()
}
#[no_mangle] pub extern "C" fn lc_lyric_pos(pos:i64, off:i64)->i64 { native_lyric_pos(pos, off) }

// —— JNI（Android only）——
#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativeNormalize<'a>(
    mut env: jni::JNIEnv<'a>, _: jni::objects::JObject<'a>, raw: jni::objects::JString<'a>,
) -> jni::objects::JString<'a> {
    let s: String = env.get_string(&raw).map(|x| x.into()).unwrap_or_default();
    env.new_string(native_normalize(&s)).unwrap_or_default()
}
#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativeLyricPos(
    _: jni::JNIEnv, _: jni::objects::JObject, pos: jni::sys::jlong, off: jni::sys::jlong,
) -> jni::sys::jlong { native_lyric_pos(pos, off) }

#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativeSimilarity<'a>(
    mut env: jni::JNIEnv<'a>, _: jni::objects::JObject<'a>, a: jni::objects::JString<'a>, b: jni::objects::JString<'a>,
) -> jni::objects::JString<'a> {
    let sa: String = env.get_string(&a).map(|x| x.into()).unwrap_or_default();
    let sb: String = env.get_string(&b).map(|x| x.into()).unwrap_or_default();
    env.new_string(native_similarity(&sa, &sb)).unwrap_or_default()
}
#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativeVariant<'a>(
    mut env: jni::JNIEnv<'a>, _: jni::objects::JObject<'a>, title: jni::objects::JString<'a>,
) -> jni::objects::JString<'a> {
    let s: String = env.get_string(&title).map(|x| x.into()).unwrap_or_default();
    env.new_string(native_variant(&s)).unwrap_or_default()
}
#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativeQualityRank(
    mut _env: jni::JNIEnv, _: jni::objects::JObject, q: jni::objects::JString,
) -> jni::sys::jint {
    let s: String = _env.get_string(&q).map(|x| x.into()).unwrap_or_default();
    native_quality_rank(&s)
}
#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativeProbe<'a>(
    mut env: jni::JNIEnv<'a>, _: jni::objects::JObject<'a>, status: jni::sys::jint, ct: jni::objects::JString<'a>,
) -> jni::objects::JString<'a> {
    let s: String = env.get_string(&ct).map(|x| x.into()).unwrap_or_default();
    env.new_string(native_probe(status, &s)).unwrap_or_default()
}

#[cfg(test)] mod tests {
  use super::*;
  #[test] fn core_native_functions(){
    assert_eq!(native_normalize("晴天 (Live)"),"晴天live");
    assert_eq!(native_similarity("晴天","晴天live"),"0.3333333333333333");
    assert_eq!(native_variant("晴天Remix"),"remix");
    assert_eq!(native_quality_rank("flac"),4);
    assert_eq!(native_probe(404,"audio/mpeg"),"BadStatus");
    assert_eq!(native_lyric_pos(500,1000),0);
    assert_eq!(native_pick_best("晴天","周杰伦",269000,"h1","晴天","周杰伦",269),0);
    assert_eq!(native_quality_label("flac"),"无损");
    assert_eq!(native_file_size(1048576),"1MB");
  }
}

#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativePickBest(
    mut env: jni::JNIEnv, _: jni::objects::JObject, lt: jni::objects::JString, la: jni::objects::JString,
    ld: jni::sys::jlong, ch: jni::objects::JString, ct: jni::objects::JString, ca: jni::objects::JString, cd: jni::sys::jlong,
) -> jni::sys::jint {
    let mut s=|x:&jni::objects::JString|->String{env.get_string(x).map(|v|v.into()).unwrap_or_default()};
    native_pick_best(&s(&lt), &s(&la), ld, &s(&ch), &s(&ct), &s(&ca), cd)
}

#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativeQualityLabel<'a>(
    mut env: jni::JNIEnv<'a>, _: jni::objects::JObject<'a>, q: jni::objects::JString<'a>,
) -> jni::objects::JString<'a> {
    let s: String = env.get_string(&q).map(|x| x.into()).unwrap_or_default();
    env.new_string(native_quality_label(&s)).unwrap_or_default()
}
#[cfg(target_os = "android")]
#[no_mangle]
pub extern "system" fn Java_com_luolinmusic_core_LuolinCore_nativeFileSize<'a>(
    mut _env: jni::JNIEnv<'a>, _: jni::objects::JObject<'a>, bytes: jni::sys::jlong,
) -> jni::objects::JString<'a> { _env.new_string(native_file_size(bytes)).unwrap_or_default() }
