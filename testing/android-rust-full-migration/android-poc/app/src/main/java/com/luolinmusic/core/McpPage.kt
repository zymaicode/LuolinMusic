package com.luolinmusic.core

import android.content.Context

/** MCP（ADR-010 迁移）*/
class McpPage(ctx: Context) : RustListView(ctx, "MCP", listOf("晴天", "flac"), { LuolinCore.nativeVariant(it) })