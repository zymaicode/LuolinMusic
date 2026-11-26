package com.luolinmusic.core

import android.content.Context

/** 歌单（ADR-010 迁移）*/
class PlaylistPage(ctx: Context) : RustListView(ctx, "歌单", listOf("晴天", "Qing Tian"), { LuolinCore.nativeVariant(it) })