package com.luolinmusic.core

import android.content.Context

/** 播放页（ADR-010 迁移）*/
class PlayerPage(ctx: Context) : RustListView(ctx, "播放页", listOf("晴天", "晴天 (Live)"), { LuolinCore.nativeNormalize(it) })