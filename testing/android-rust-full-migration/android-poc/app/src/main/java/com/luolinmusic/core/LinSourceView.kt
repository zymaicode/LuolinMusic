package com.luolinmusic.core

import android.content.Context
import android.widget.*

/** 洛林音源页 Wave3a：用 Rust core 的音质档位/探测判定（JNI）。 */
class LinSourceView(ctx: Context) : ScrollView(ctx) {
    init {
        val box = LinearLayout(ctx).apply { orientation = LinearLayout.VERTICAL; setPadding(48, 40, 48, 48) }
        box.addView(TextView(ctx).apply { text = "洛林音源 · Rust core 治理"; textSize = 20f })
        val checks = listOf(
            "128k" to "标准音质", "320k" to "高音质", "flac" to "无损音质"
        )
        for ((q, label) in checks) {
            val rank = LuolinCore.nativeQualityRank(q)
            box.addView(TextView(ctx).apply { text = "$label($q) → 档位 $rank"; textSize = 14f; setPadding(0, 18, 0, 0) })
        }
        box.addView(TextView(ctx).apply {
            text = "探测 404/audio → ${LuolinCore.nativeProbe(404, "audio/mpeg")}"
            textSize = 14f; setPadding(0, 18, 0, 0)
        })
        addView(box)
    }
}