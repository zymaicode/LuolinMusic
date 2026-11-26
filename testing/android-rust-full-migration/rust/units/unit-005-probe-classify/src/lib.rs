//! unit-005: LinUrlProbe.classify + LuolinSourceService._classify 的 Rust 移植。
//! 逐字节一致（ADR-003）。状态判定优先于 content-type（复现 Dart 顺序）。
#[derive(Debug,PartialEq,Eq)]
pub enum ProbeVerdict { Ok, NetTimeout, NetError, NotAudio, BadStatus }
pub fn classify(status:i32, content_type:&str) -> ProbeVerdict {
    let status_ok = status==200 || status==206;
    let ct = content_type.to_lowercase();
    let audio_ok = ct.contains("audio/") || ct.contains("video/") || ct.contains("application/octet-stream");
    if !status_ok { return ProbeVerdict::BadStatus; }
    if !audio_ok { return ProbeVerdict::NotAudio; }
    ProbeVerdict::Ok
}

#[derive(Debug,PartialEq,Eq)]
pub enum FailKind { None, Net, Auth, Gone, Srv, Rate, Right }
pub fn fail_classify(msg: Option<&str>) -> FailKind {
    let m = msg.unwrap_or("").to_lowercase();
    if msg.is_none() { return FailKind::Srv; }
    if m.contains("503")||m.contains("502")||m.contains("500") { return FailKind::Srv; }
    if m.contains("401")||m.contains("403")||m.contains("无权")||m.contains("vip") { return FailKind::Right; }
    if m.contains("404")||m.contains("下架")||m.contains("gone") { return FailKind::Gone; }
    if m.contains("429")||m.contains("rate") { return FailKind::Rate; }
    if m.contains("timeout")||m.contains("超时")||m.contains("socket") { return FailKind::Net; }
    FailKind::Srv
}