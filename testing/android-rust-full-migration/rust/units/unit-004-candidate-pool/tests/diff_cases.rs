use candidate_pool_port::*;

#[test] fn diff_recording_id(){
  let c:&[(&str,&str,i64,&str)]=&[
    ("晴天","周杰伦",269,"晴天|周杰伦|269"),
    ("晴天 (Live)","周杰伦",269,"晴天live|周杰伦|269"),
    ("周杰伦 - 晴天","周杰伦",269,"周杰伦晴天|周杰伦|269"),
    ("🎵Music🎵","未知艺术家",180,"music|未知艺术家|180"),
  ]; for (t,a,s,e) in c { assert_eq!(recording_id(t,a,*s),*e); } }
#[test] fn diff_variant_of(){ let c:&[(&str,&str)]=&[
    ("晴天",""),
    ("晴天 (Live)","live"),
    ("Live版","live"),
    ("伴奏","伴奏"),
    ("晴天Remix","remix"),
    ("晴天COVER","cover"),
    ("正常",""),
  ]; for (t,e) in c { assert_eq!(variant_of(t),*e); } }

#[test] fn score_cases(){
  assert_eq!(score("晴天","周杰伦",269,"叶惠美",Some("128k"),"晴天","周杰伦",269,"叶惠美",Some("flac")),100);
  assert_eq!(score("晴天","周杰伦",269,"叶惠美",Some("flac"),"晴天 (Live)","周杰伦",271,"其他",Some("128k")),45);
  assert_eq!(score("晴天","周杰伦",269,"叶惠美",Some("320k"),"晴天","周杰伦",280,"叶惠美",Some("128k")),0);
}