package com.luolinmusic.core

/** Rust core 的 JNI 薄壳（ADR-007）。全部业务逻辑在 libluolin_core.so。 */
object LuolinCore {
    init { System.loadLibrary("luolin_core") }
    external fun nativeNormalize(raw: String): String
    external fun nativeSimilarity(a: String, b: String): String
    external fun nativeVariant(title: String): String
    external fun nativeQualityRank(q: String): Int
    external fun nativeProbe(status: Int, contentType: String): String
    external fun nativeLyricPos(posMs: Long, offsetMs: Long): Long
    external fun nativeQualityLabel(q: String): String
    external fun nativeFileSize(bytes: Long): String
    external fun nativePickBest(lt: String, la: String, ld: Long, ch: String, ct: String, ca: String, cd: Long): Int
}