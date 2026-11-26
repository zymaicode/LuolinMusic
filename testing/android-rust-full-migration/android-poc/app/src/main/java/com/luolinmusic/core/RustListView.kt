package com.luolinmusic.core

import android.content.Context
import android.widget.*

/** 通用列表页：Wave3b/c/d/e 各页面复用。每行的匹配/判定由 Rust core JNI 提供。 */
open class RustListView(ctx: Context, title: String, items: List<String>, rustFn: (String)->String) : ScrollView(ctx) {
    init {
        val box = LinearLayout(ctx).apply { orientation = LinearLayout.VERTICAL; setPadding(48, 40, 48, 48) }
        box.addView(TextView(ctx).apply { text = title; textSize = 20f })
        box.addView(TextView(ctx).apply { text = "逻辑由 Rust core 提供（JNI）"; textSize = 12f; setTextColor(0xFF888888.toInt()); setPadding(0,4,0,16) })
        for (item in items) {
            box.addView(TextView(ctx).apply { text = "$item  →  ${rustFn(item)}"; textSize = 14f; setPadding(0,14,0,0) })
        }
        addView(box)
    }
}