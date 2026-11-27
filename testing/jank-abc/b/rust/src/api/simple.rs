//! Flutter Rust Bridge API：暴露已迁单元给 Dart（UI 层零改动）。
use song_match_port as sm;
use candidate_pool_port as cp;
use probe_classify_port as pc;
use lyric_timeline_port as lt;
use format_port as fmt;

#[flutter_rust_bridge::frb(sync)] pub fn normalize(raw: String) -> String { sm::normalize_for_match(&raw) }
#[flutter_rust_bridge::frb(sync)] pub fn similarity(a: String, b: String) -> f64 { sm::bigram_similarity(&a, &b) }
#[flutter_rust_bridge::frb(sync)] pub fn similarity_string(a: String, b: String) -> String { sm::dart_double_to_string(sm::bigram_similarity(&a, &b)) }
#[flutter_rust_bridge::frb(sync)] pub fn quality_rank(q: String) -> i32 { cp::quality_rank(Some(&q)) }
#[flutter_rust_bridge::frb(sync)] pub fn variant_of(title: String) -> String { cp::variant_of(&title) }
#[flutter_rust_bridge::frb(sync)] pub fn probe_verdict(status: i32, ct: String) -> String { format!("{:?}", pc::classify(status, &ct)) }
#[flutter_rust_bridge::frb(sync)] pub fn lyric_pos(pos: i64, off: i64) -> i64 { lt::display_position(pos, off) }
#[flutter_rust_bridge::frb(sync)] pub fn quality_label(q: String) -> String { fmt::local_quality_label(Some(&q)).unwrap_or_default() }
#[flutter_rust_bridge::frb(sync)] pub fn file_size(bytes: i64) -> String { fmt::format_file_size(bytes) }

#[flutter_rust_bridge::frb(init)]
pub fn init_app() { flutter_rust_bridge::setup_default_user_utils(); }