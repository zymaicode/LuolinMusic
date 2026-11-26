package com.luolinmusic.core

import android.content.Context

/** 本地音乐（ADR-010 迁移）*/
class LibraryPage(ctx: Context) : RustListView(ctx, "本地音乐", listOf("晴天", "晴天 (Live)", "Qing Tian"), { LuolinCore.nativeNormalize(it) })