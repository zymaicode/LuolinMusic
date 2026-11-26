package com.luolinmusic.core

import android.content.Context

/** 听歌识曲（ADR-010 迁移）*/
class RecognitionPage(ctx: Context) : RustListView(ctx, "听歌识曲", listOf("晴天", "晴天Remix"), { LuolinCore.nativeSimilarity(LuolinCore.nativeNormalize("晴天"), LuolinCore.nativeNormalize(it)) })