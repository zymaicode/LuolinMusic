package com.luolinmusic.core

import android.content.Context
import android.widget.*

/** 发现页 Wave3a：用 Rust core 做歌曲智能匹配（JNI），验证真实页面→Rust 链路。 */
class DiscoverView(ctx: Context) : ScrollView(ctx) {
    init {
        val box = LinearLayout(ctx).apply { orientation = LinearLayout.VERTICAL; setPadding(48, 40, 48, 48) }
        box.addView(TextView(ctx).apply { text = "发现 · Rust core 智能匹配"; textSize = 20f })
        val local = "晴天"
        val candidates = listOf("晴天", "晴天 (Live)", "晴天Remix", "Qing Tian")
        for (c in candidates) {
            // JNI 调 Rust：normalize 归一化 + similarity 相似度（逐字节等价已在 unit-002 验证）
            val n = LuolinCore.nativeNormalize(c)
            val sim = LuolinCore.nativeSimilarity(LuolinCore.nativeNormalize(local), n)
            val row = TextView(ctx).apply {
                text = "$c  →  归一:$n  相似度:$sim"
                textSize = 14f; setPadding(0, 18, 0, 0)
            }
            box.addView(row)
        }
        addView(box)
    }
}