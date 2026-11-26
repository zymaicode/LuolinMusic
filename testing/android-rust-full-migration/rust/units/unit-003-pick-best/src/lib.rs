//! unit-003: SongMatchProvider.pickBestCandidate 核心评分（返回最佳候选index，-1=无）。
//! 等价标准（ADR-003）：逐字节一致。输入扁平化（无需跨语言复杂类型）。
use song_match_port::{normalize_for_match, bigram_similarity};
pub struct Candidate { pub hash: String, pub title: String, pub artist: String, pub dur_sec: i64 }
fn is_unknown_artist(a:&str)->bool { let v=a.trim(); v.is_empty()||v=="未知歌手"||v=="未知艺术家" }
pub fn pick_best(local_title:&str, local_artist:&str, local_dur_ms:i64, cands:&[Candidate])->i32 {
    let nt=normalize_for_match(local_title); if nt.is_empty(){return -1;}
    let ua=is_unknown_artist(local_artist); let na=if ua{String::new()}else{normalize_for_match(local_artist)};
    let mut best=-1; let mut bs=0.0f64;
    for (i,c) in cands.iter().enumerate() {
        if c.hash.is_empty(){continue;} let ct=normalize_for_match(&c.title); if ct.is_empty(){continue;}
        let ts=bigram_similarity(&nt,&ct); if ts<0.85{continue;}
        let ca=normalize_for_match(&c.artist);
        let ok=ua||ca.is_empty()||ca==na||ca.contains(&na)||na.contains(&ca); if !ok{continue;}
        let cd=c.dur_sec*1000; if cd==0||local_dur_ms==0{continue;} let diff=(cd-local_dur_ms).abs(); if diff>2000{continue;}
        let ds=1.0-((diff as f64)/2000.0).clamp(0.0,1.0); let asim=if ua{0.5}else if ca.is_empty(){0.4}else{1.0};
        let sc=ts*0.6+asim*0.25+ds*0.15; if sc>bs{bs=sc;best=i as i32;}
    } best
}