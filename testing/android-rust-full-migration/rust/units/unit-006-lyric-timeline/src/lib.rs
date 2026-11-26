//! unit-006: lyricDisplayPosition/lyricSeekPosition 的 Rust 移植（逐字节一致）。
pub fn display_position(pos_ms:i64, offset_ms:i64)->i64 { (pos_ms-offset_ms).max(0) }
pub fn seek_position(ts_ms:i64, offset_ms:i64)->i64 { (ts_ms+offset_ms).max(0) }