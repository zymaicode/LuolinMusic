package com.luolinmusic.core

import android.content.Context

/** 音源健康度（ADR-010 迁移）*/
class LinHealthPage(ctx: Context) : RustListView(ctx, "音源健康度", listOf("晴天", "晴天 (Live)"), { LuolinCore.nativeSimilarity(LuolinCore.nativeNormalize("晴天"), LuolinCore.nativeNormalize(it)) })