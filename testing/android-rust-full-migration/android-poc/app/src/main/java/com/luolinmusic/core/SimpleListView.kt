package com.luolinmusic.core

import android.content.Context
import android.widget.*

/** 通用占位列表页（Wave3b/3c 待迁移）。 */
class SimpleListView(ctx: Context, title: String, subtitle: String) : LinearLayout(ctx) {
    init {
        orientation = VERTICAL; setPadding(48, 40, 48, 48)
        addView(TextView(ctx).apply { text = title; textSize = 20f })
        addView(TextView(ctx).apply { text = subtitle; textSize = 14f; setPadding(0, 24, 0, 0) })
    }
}