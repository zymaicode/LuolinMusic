package com.luolinmusic.core

import android.content.Context
import android.provider.MediaStore
import android.widget.*

/** 搜索页（真实功能）：本地曲库关键词搜索，Rust core 相似度评分排序（JNI）。 */
class SearchRealView(ctx: Context) : LinearLayout(ctx) {
    data class Track(val name: String, val artist: String)
    init {
        orientation = VERTICAL; setPadding(48, 40, 48, 48)
        addView(TextView(ctx).apply { text = "搜索 · Rust core 评分"; textSize = 20f })
        val input = EditText(ctx).apply { hint = "输入歌名"; textSize = 15f }
        addView(input)
        val resultBox = LinearLayout(ctx).apply { orientation = VERTICAL }
        addView(resultBox)
        val tracks = scan(ctx)
        input.addTextChangedListener(object : android.text.TextWatcher {
            override fun beforeTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            override fun onTextChanged(s: CharSequence?, a: Int, b: Int, c: Int) {}
            override fun afterTextChanged(s: android.text.Editable?) {
                resultBox.removeAllViews()
                val kw = LuolinCore.nativeNormalize(s?.toString() ?: "")
                if (kw.isEmpty()) return
                val scored = tracks.map { t ->
                    val sim = LuolinCore.nativeSimilarity(kw, LuolinCore.nativeNormalize(t.name))
                    Pair(t, sim.toDoubleOrNull() ?: 0.0)
                }.filter { it.second > 0.0 }.sortedByDescending { it.second }.take(15)
                for ((t, score) in scored) {
                    resultBox.addView(TextView(ctx).apply {
                        text = "${t.name} · ${t.artist} → $score"; textSize = 13f; setPadding(0,10,0,0)
                    })
                }
            }
        })
    }
    private fun scan(ctx: Context): List<Track> {
        val out = mutableListOf<Track>()
        val cur = ctx.contentResolver.query(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            arrayOf(MediaStore.Audio.Media.TITLE, MediaStore.Audio.Media.ARTIST),
            "${MediaStore.Audio.Media.IS_MUSIC} != 0", null, null)
        cur?.use { c -> val iN=c.getColumnIndex(MediaStore.Audio.Media.TITLE); val iA=c.getColumnIndex(MediaStore.Audio.Media.ARTIST)
            while(c.moveToNext()) out.add(Track(c.getString(iN)?:"",c.getString(iA)?:"")) }
        return out
    }
}