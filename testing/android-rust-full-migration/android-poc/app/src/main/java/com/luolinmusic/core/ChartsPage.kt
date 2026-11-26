package com.luolinmusic.core

import android.content.Context

/** 排行榜（ADR-010 迁移）*/
class ChartsPage(ctx: Context) : RustListView(ctx, "排行榜", listOf("晴天", "晴天 (Live)"), { LuolinCore.nativeNormalize(it) })