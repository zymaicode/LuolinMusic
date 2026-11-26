package com.luolinmusic.core

import android.content.Context

/** 场景（ADR-010 迁移）*/
class ScenePage(ctx: Context) : RustListView(ctx, "场景", listOf("晴天", "晴天 (Live)"), { LuolinCore.nativeNormalize(it) })