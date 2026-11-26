use probe_classify_port::*;

#[test] fn diff_classify(){
  assert_eq!(classify(200,"audio/mpeg"),ProbeVerdict::Ok);
  assert_eq!(classify(206,"video/mp4"),ProbeVerdict::Ok);
  assert_eq!(classify(200,"application/octet-stream"),ProbeVerdict::Ok);
  assert_eq!(classify(200,"text/html"),ProbeVerdict::NotAudio);
  assert_eq!(classify(404,"audio/mpeg"),ProbeVerdict::BadStatus);
  assert_eq!(classify(500,"AUDIO/MPEG"),ProbeVerdict::BadStatus);
  assert_eq!(classify(200,"Audio/Flac"),ProbeVerdict::Ok);
}
#[test] fn diff_fail_classify(){
  assert_eq!(fail_classify(Some("503")),FailKind::Srv);
  assert_eq!(fail_classify(Some("403 VIP")),FailKind::Right);
  assert_eq!(fail_classify(Some("404 下架")),FailKind::Gone);
  assert_eq!(fail_classify(Some("429 rate limit")),FailKind::Rate);
  assert_eq!(fail_classify(Some("timeout")),FailKind::Net);
  assert_eq!(fail_classify(Some("超时")),FailKind::Net);
  assert_eq!(fail_classify(Some("socket error")),FailKind::Net);
  assert_eq!(fail_classify(Some("普通错误")),FailKind::Srv);
  assert_eq!(fail_classify(None),FailKind::Srv);
}