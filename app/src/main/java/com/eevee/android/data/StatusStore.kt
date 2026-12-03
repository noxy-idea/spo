package com.eevee.android.data

import android.content.Context
import org.json.JSONObject
import java.io.File

data class StatusItem(val id: String, val ok: Boolean, val detail: String)

object StatusStore {
    private fun file(ctx: Context) = File(ctx.getExternalFilesDir(null), "status.json")

    fun load(ctx: Context): List<StatusItem> {
        val f = file(ctx)
        if (!f.exists()) return emptyList()
        return runCatching {
            val arr = JSONObject(f.readText()).getJSONArray("items")
            (0 until arr.length()).map {
                val o = arr.getJSONObject(it)
                StatusItem(o.getString("id"), o.getBoolean("ok"), o.getString("detail"))
            }
        }.getOrDefault(emptyList())
    }

    val labels = linkedMapOf(
        "premium" to "Premium 偽装 (ProductState)",
        "ads" to "広告・アップセル除去",
        "track_rows" to "アーティストの曲行表示",
        "quality" to "高音質の選択解放",
        "settings_entry" to "設定行の注入",
    )
}
