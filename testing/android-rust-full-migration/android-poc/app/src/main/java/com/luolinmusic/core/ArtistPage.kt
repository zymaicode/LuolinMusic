package com.luolinmusic.core

import android.content.Context

/** 歌手（ADR-010 迁移）*/
class ArtistPage(ctx: Context) : RustListView(ctx, "歌手", listOf("晴天", "晴天Remix"), { LuolinCore.nativeNormalize(it) })