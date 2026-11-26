package com.luolinmusic.core

import android.content.Context

/** 我的（ADR-010 迁移）*/
class UserPage(ctx: Context) : RustListView(ctx, "我的", listOf("128k", "flac"), { LuolinCore.nativeQualityRank(it).toString() })