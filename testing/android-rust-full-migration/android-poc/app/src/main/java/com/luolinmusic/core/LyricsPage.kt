package com.luolinmusic.core

import android.content.Context

/** 歌词（ADR-010 迁移）*/
class LyricsPage(ctx: Context) : RustListView(ctx, "歌词", listOf("晴天", "Qing Tian"), { LuolinCore.nativeSimilarity(LuolinCore.nativeNormalize("晴天"), LuolinCore.nativeNormalize(it)) })