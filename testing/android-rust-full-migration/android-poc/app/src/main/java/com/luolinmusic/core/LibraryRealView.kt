package com.luolinmusic.core

import android.content.Context
import android.provider.MediaStore
import android.widget.*
import android.database.Cursor

/** 本地音乐页（真实数据）：MediaStore 扫描 + Rust core 归一化/音质/大小（JNI）。 */
class LibraryRealView(ctx: Context) : ScrollView(ctx) {
    data class Track(val name: String, val artist: String, val durMs: Long, val size: Long)
    init {
        val box = LinearLayout(ctx).apply { orientation = LinearLayout.VERTICAL; setPadding(48, 40, 48, 48) }
        box.addView(TextView(ctx).apply { text = "本地音乐 · 真实曲库"; textSize = 20f })
        box.addView(TextView(ctx).apply { text = "MediaStore 扫描 + Rust core JNI"; textSize = 12f; setTextColor(0xFF888888.toInt()); setPadding(0,4,0,16) })
        val tracks = scanMediaStore(ctx)
        box.addView(TextView(ctx).apply { text = "扫描到 ${tracks.size} 首"; textSize = 14f; setPadding(0,0,0,12) })
        for (t in tracks.take(30)) {
            val norm = LuolinCore.nativeNormalize(t.name)
            val size = LuolinCore.nativeFileSize(t.size)
            box.addView(TextView(ctx).apply {
                text = "${t.name} · ${t.artist} → $norm | $size"
                textSize = 13f; setPadding(0,10,0,0)
            })
        }
        addView(box)
    }
    private fun scanMediaStore(ctx: Context): List<Track> {
        val out = mutableListOf<Track>()
        val uri = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val proj = arrayOf(MediaStore.Audio.Media.TITLE, MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.DURATION, MediaStore.Audio.Media.SIZE)
        val sel = "${MediaStore.Audio.Media.IS_MUSIC} != 0"
        val cur: Cursor? = ctx.contentResolver.query(uri, proj, sel, null, null)
        cur?.use { c ->
            val iN = c.getColumnIndex(MediaStore.Audio.Media.TITLE)
            val iA = c.getColumnIndex(MediaStore.Audio.Media.ARTIST)
            val iD = c.getColumnIndex(MediaStore.Audio.Media.DURATION)
            val iS = c.getColumnIndex(MediaStore.Audio.Media.SIZE)
            while (c.moveToNext()) {
                out.add(Track(c.getString(iN) ?: "", c.getString(iA) ?: "",
                    c.getLong(iD), c.getLong(iS)))
            }
        }
        return out
    }
}