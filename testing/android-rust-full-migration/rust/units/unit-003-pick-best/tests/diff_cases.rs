use pick_best_port::*;
#[test] fn diff_pick(){
  let c1=vec![Candidate{hash:"h1".into(),title:"晴天".into(),artist:"周杰伦".into(),dur_sec:269},Candidate{hash:"h2".into(),title:"晴天 (Live)".into(),artist:"周杰伦".into(),dur_sec:271}];
  assert_eq!(pick_best("晴天","周杰伦",269000,&c1),0);
  let c2=vec![Candidate{hash:"h1".into(),title:"晴天".into(),artist:"周杰伦".into(),dur_sec:269}];
  assert_eq!(pick_best("晴天","未知艺术家",269000,&c2),0);
  let c3=vec![Candidate{hash:"h1".into(),title:"晴天".into(),artist:"其他".into(),dur_sec:269},Candidate{hash:"h2".into(),title:"晴天".into(),artist:"周杰伦".into(),dur_sec:280}];
  assert_eq!(pick_best("晴天","周杰伦",269000,&c3),-1);
  assert_eq!(pick_best("","周杰伦",269000,&c2),-1);
}