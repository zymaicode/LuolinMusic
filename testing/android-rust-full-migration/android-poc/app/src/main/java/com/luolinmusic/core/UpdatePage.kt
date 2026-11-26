package com.luolinmusic.core

import android.content.Context

/** 更新（ADR-010 迁移）*/
class UpdatePage(ctx: Context) : RustListView(ctx, "更新", listOf("晴天", "Qing Tian"), { LuolinCore.nativeNormalize(it) })