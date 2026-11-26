//! unit-002: SongMatchProvider.normalizeForMatch + bigramSimilarity 的 Rust 移植。
//! 等价标准（ADR-003）：逐字节一致。Ground truth: app-cases/unit-002-cases.txt
use std::sync::LazyLock;
use regex::Regex;

// Dart: RegExp(r'[\s\p{P}\p{S}]', unicode: true)
static NOISE: LazyLock<Regex> = LazyLock::new(|| {
    Regex::new(r"[\s\p{P}\p{S}]").unwrap()
});

/// Dart normalizeForMatch: toLowerCase() + 去空白/标点/符号（按 Unicode rune）
pub fn normalize_for_match(raw: &str) -> String {
    // [Luolin] 逐字节等价：Dart toLowerCase 对 U+0130(İ) 产出单个 'i'，
    // Rust 产出 'i'+U+0307(组合点)。先替换再 lower，复现 Dart 语义。
    let dart_lower: String = raw.chars().map(|c| if c == '\u{0130}' {'i'} else {c}).collect();
    let lower = dart_lower.to_lowercase();
    let mut out = String::new();
    for ch in lower.chars() {
        if NOISE.is_match(ch.to_string().as_str()) { continue; }
        out.push(ch);
    }
    out
}

/// Dart bigramSimilarity: 双字组 Dice 相似度；返回 f64（Dart double = f64）
pub fn bigram_similarity(a: &str, b: &str) -> f64 {
    if a.is_empty() || b.is_empty() { return 0.0; }
    if a == b { return 1.0; }
    let ac: Vec<char> = a.chars().collect();
    let bc: Vec<char> = b.chars().collect();
    if ac.len() < 2 || bc.len() < 2 { return if a == b {1.0} else {0.0}; }
    // Dart substring(i,i+2) 按 UTF-16 code unit；这里用 char 近似（见 known-diffs）
    let mut grams: std::collections::HashMap<String,i32> = std::collections::HashMap::new();
    for i in 0..ac.len()-1 { let g: String = ac[i..i+2].iter().collect(); *grams.entry(g).or_insert(0)+=1; }
    let mut hits = 0;
    for i in 0..bc.len()-1 { let g: String = bc[i..i+2].iter().collect();
      if let Some(c) = grams.get_mut(&g) { if *c>0 { hits+=1; *c-=1; } } }
    (2 * hits) as f64 / ((ac.len()-1 + bc.len()-1) as f64)
}

#[cfg(test)] mod tests {
  use super::*;
  #[test] fn cases_normalize() {
    assert_eq!(normalize_for_match("晴天 (Live)"), "晴天live");
    assert_eq!(normalize_for_match("Qing Tian!"), "qingtian");
    assert_eq!(normalize_for_match("🎵Music🎵"), "music");
    assert_eq!(normalize_for_match("  A  B  "), "ab");
    assert_eq!(normalize_for_match("İstanbul"), "istanbul");
    assert_eq!(normalize_for_match("straße"), "straße");
  }
  #[test] fn cases_similarity() {
    assert_eq!(bigram_similarity("晴天","晴天"), 1.0);
    assert_eq!(bigram_similarity("abc","abd"), 0.5);
    assert_eq!(bigram_similarity("音乐","乐器"), 0.0);
  }
}
/// Dart double.toString() 逐字节复现：整数值带 .0，其余由 Rust f64 Display 给出（Dart/Rust 最短表示一致）。
pub fn dart_double_to_string(v: f64) -> String {
    if v == v.trunc() && v.is_finite() {
        // Dart: 1.0 -> "1.0", 0.0 -> "0.0"
        format!("{:.1}", v)
    } else {
        format!("{}", v)
    }
}