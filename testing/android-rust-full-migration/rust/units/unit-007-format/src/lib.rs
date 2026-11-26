//! unit-007: localQualityLabel / formatFileSize / findLineIndex 的 Rust 移植（逐字节一致）。
pub fn local_quality_label(q: Option<&str>) -> Option<String> {
    match q { Some("128")=>Some("标准".into()), Some("320")=>Some("高音质".into()),
      Some("flac")=>Some("无损".into()), Some("high")=>Some("Hi-Res".into()), _=>None }
}
pub fn format_file_size(bytes: i64) -> String {
    if bytes<=0 { return String::new(); }
    if bytes < 1024*1024 { format!("{}KB", (bytes as f64/1024.0).round() as i64) }
    else { format!("{}MB", (bytes as f64/(1024.0*1024.0)).round() as i64) }
}
/// Dart _findLineIndex: 二分找最后一个 startTime<=posMs 的行，无则-1。
pub fn find_line_index(start_times: &[i64], pos_ms: i64) -> i32 {
    let mut lo=0i32; let mut hi=start_times.len() as i32-1; let mut idx=-1;
    while lo<=hi { let mid=(lo+hi)>>1;
      if start_times[mid as usize]<=pos_ms { idx=mid; lo=mid+1; } else { hi=mid-1; } }
    idx
}