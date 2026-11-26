package com.luolinmusic.core

import android.content.Context

/** 专辑（ADR-010 迁移）*/
class AlbumPage(ctx: Context) : RustListView(ctx, "专辑", listOf("晴天", "Qing Tian"), { LuolinCore.nativeVariant(it) })