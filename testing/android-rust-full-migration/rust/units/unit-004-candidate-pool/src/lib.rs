//! unit-004: CandidatePool 纯静态函数（recordingId/variantOf/score/qualityRank）Rust 移植。
//! 等价标准（ADR-003）：逐字节一致。Ground truth: unit-004-cases.txt
use song_match_port::normalize_for_match;

pub fn recording_id(title:&str, artist:&str, sec:i64) -> String {
    format!("{}|{}|{}", normalize_for_match(title), normalize_for_match(artist), sec)
}

pub fn variant_of(title:&str) -> String {
    let t = title.to_lowercase();
    for v in ["live","伴奏","翻唱","remix","加速","dj","cover","现场"] {
        if t.contains(v) { return v.to_string(); }
    }
    String::new()
}

pub fn quality_rank(q: Option<&str>) -> i32 {
    match q {
        Some("flac24bit")|Some("flac")|Some("无损音质") => 4,
        Some("320k")|Some("高音质") => 3,
        Some("128k")|Some("标准音质") => 2,
        _ => 1,
    }
}

pub fn score(bt:&str,ba:&str,bdur:i64,balbum:&str,bq:Option<&str>,
            ct:&str,ca:&str,cdur:i64,calbum:&str,cq:Option<&str>) -> i32 {
    let mut s=0;
    let t=normalize_for_match(bt); let t2=normalize_for_match(ct);
    if t==t2 { s+=40; }
    let a=normalize_for_match(ba); let a2=normalize_for_match(ca);
    if !a.is_empty() && !a2.is_empty() && (a.contains(&a2)||a2.contains(&a)) { s+=25; }
    let diff=(bdur-cdur).abs();
    if diff<=3 { s+=20; } else if diff<=8 { s+=8; } else { return 0; }
    if !balbum.is_empty() && balbum==calbum { s+=10; }
    if quality_rank(cq)>=quality_rank(bq) { s+=5; }
    s
}