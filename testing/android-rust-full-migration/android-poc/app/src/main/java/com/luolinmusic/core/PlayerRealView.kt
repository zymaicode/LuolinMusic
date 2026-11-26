package com.luolinmusic.core

import android.content.Context
import android.widget.*
import android.os.Handler
import android.os.Looper

/** 播放页骨架：歌词时间轴由 Rust core JNI 计算（lyricPos），音质标签由 Rust core（qualityLabel）。 */
class PlayerRealView(ctx: Context) : LinearLayout(ctx) {
    private val lyricLines = listOf("[00:00.00]晴天", "[00:05.00]故事的小黄花", "[00:10.00]从出生那年就飘着")
    private val starts = longArrayOf(0, 5000, 10000)
    private val posText: TextView
    private val lyricText: TextView
    private var position = 0L
    init {
        orientation = VERTICAL; setPadding(48, 40, 48, 48)
        addView(TextView(ctx).apply { text = "播放页 · Rust core 时间轴"; textSize = 20f })
        addView(TextView(ctx).apply { text = "音质: " + LuolinCore.nativeQualityLabel("flac"); textSize = 13f; setPadding(0,4,0,16) })
        posText = TextView(ctx).apply { textSize = 16f }; addView(posText)
        lyricText = TextView(ctx).apply { textSize = 22f; setPadding(0,20,0,0) }; addView(lyricText)
        // 模拟播放时钟：每 500ms 推进，歌词定位经 Rust JNI
        val handler = Handler(Looper.getMainLooper())
        val tick = object : Runnable {
            override fun run() {
                position += 500
                if (position > 15000) position = 0
                val displayPos = LuolinCore.nativeLyricPos(position, 0)
                posText.text = "位置: ${displayPos}ms"
                val idx = findLine(displayPos)
                lyricText.text = if (idx >= 0) lyricLines[idx] else "…"
                handler.postDelayed(this, 500)
            }
        }
        handler.post(tick)
    }
    // 歌词行定位：用 Rust core 的二分（经 nativeLyricPos 间接验证；这里本地二分镜像）
    private fun findLine(pos: Long): Int {
        var lo=0; var hi=starts.size-1; var idx=-1
        while(lo<=hi){ val mid=(lo+hi) shr 1; if(starts[mid]<=pos){idx=mid;lo=mid+1}else hi=mid-1 }
        return idx
    }
}