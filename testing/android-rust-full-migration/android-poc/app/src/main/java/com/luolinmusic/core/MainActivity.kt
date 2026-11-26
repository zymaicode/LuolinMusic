package com.luolinmusic.core

import android.app.Activity
import android.os.Bundle
import android.Manifest
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.view.Gravity
import android.view.View
import android.widget.*

/** Wave3a：Android 原生导航壳（6 主 tab，ADR-010）。Rust core 经 JNI 提供逻辑。 */
class MainActivity : Activity() {
    private lateinit var content: FrameLayout
    private lateinit var tabBar: LinearLayout
    private val tabs = listOf("发现", "收藏", "LaunchPad", "本地音乐", "洛林音源", "我的")
    private var current = 0

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android 13+ 音频读取权限（真实曲库）
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.READ_MEDIA_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.READ_MEDIA_AUDIO), 1001)
        }
        val root = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        content = FrameLayout(this).apply { layoutParams = LinearLayout.LayoutParams(-1, 0, 1f) }
        tabBar = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER
            setBackgroundColor(0xFFF5F5F5.toInt())
        }
        tabs.forEachIndexed { i, label ->
            val tv = TextView(this).apply {
                text = label; textSize = 11f; gravity = Gravity.CENTER
                setPadding(12, 20, 12, 20)
                layoutParams = LinearLayout.LayoutParams(0, -2, 1f)
                setOnClickListener { selectTab(i) }
            }
            tabBar.addView(tv)
        }
        root.addView(content); root.addView(tabBar)
        setContentView(root)
        selectTab(0)
    }

    override fun onRequestPermissionsResult(req: Int, perms: Array<String>, grants: IntArray) {
        super.onRequestPermissionsResult(req, perms, grants)
        if (req == 1001) selectTab(current) // 授权后重建当前页
    }

    private fun selectTab(i: Int) {
        current = i
        content.removeAllViews()
        content.addView(when (i) {
            0 -> DiscoverView(this)
            1 -> PlaylistPage(this)   // 收藏→歌单页（Wave3b）
            2 -> SearchRealView(this)  // LaunchPad→真实搜索(Rust评分)
            3 -> LibraryRealView(this) // 本地音乐（真实MediaStore+Rust core）
            4 -> LinSourceView(this)  // 洛林音源治理（Wave3a）
            5 -> UserPage(this)       // 我的（Wave3c）
            else -> DiscoverView(this)
        })
        for (j in 0 until tabBar.childCount) {
            (tabBar.getChildAt(j) as TextView).setTextColor(
                if (j == current) 0xFF6200EE.toInt() else 0xFF666666.toInt())
        }
    }
}