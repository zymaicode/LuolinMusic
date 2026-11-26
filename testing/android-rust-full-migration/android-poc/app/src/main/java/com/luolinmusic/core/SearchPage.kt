package com.luolinmusic.core

import android.content.Context

/** 搜索（ADR-010 迁移）*/
class SearchPage(ctx: Context) : RustListView(ctx, "搜索", listOf("晴天", "晴天Remix"), { LuolinCore.nativeSimilarity(LuolinCore.nativeNormalize("晴天"), LuolinCore.nativeNormalize(it)) })