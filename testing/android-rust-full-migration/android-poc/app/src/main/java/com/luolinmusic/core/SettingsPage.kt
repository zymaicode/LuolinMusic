package com.luolinmusic.core

import android.content.Context

/** 设置（ADR-010 迁移）*/
class SettingsPage(ctx: Context) : RustListView(ctx, "设置", listOf("晴天", "Qing Tian"), { LuolinCore.nativeNormalize(it) })