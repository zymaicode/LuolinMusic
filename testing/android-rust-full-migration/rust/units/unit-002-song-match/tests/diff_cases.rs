//! 严格 diff：对照 Dart ground truth（unit-002-cases.txt），逐字节一致。
use song_match_port::{normalize_for_match, bigram_similarity, dart_double_to_string};

#[test] fn diff_normalize_all_cases() {
  let cases: &[(&str, &str)] = &[
    ("晴天", "晴天"),
    ("晴天 (Live)", "晴天live"),
    ("Qing Tian!", "qingtian"),
    ("Hello World", "helloworld"),
    ("周杰伦 - 晴天", "周杰伦晴天"),
    ("M3（自由才是我的人生主旋律）", "m3自由才是我的人生主旋律"),
    ("为时已晚（越大越觉孤单）", "为时已晚越大越觉孤单"),
    ("🎵Music🎵", "music"),
    ("  A  B  ", "ab"),
    ("İstanbul", "istanbul"),
    ("straße", "straße"),
  ]; for (input,exp) in cases { assert_eq!(&normalize_for_match(input), exp, "input={:?}", input); } }
#[test] fn diff_similarity_all_cases() {
  let cases: &[(&str,&str,&str)] = &[
    ("晴天", "晴天", "1.0"),
    ("晴天", "晴天live", "0.3333333333333333"),
    ("abc", "abd", "0.5"),
    ("音乐", "乐器", "0.0"),
    ("a", "b", "0.0"),
    ("", "x", "0.0"),
    ("hello world", "helloWorld", "0.7368421052631579"),
  ]; for (a,b,exp) in cases { let got = dart_double_to_string(bigram_similarity(a,b));
    assert_eq!(&got, exp, "a={:?} b={:?} got={} exp={}", a,b,got,exp); } }