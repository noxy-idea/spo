package com.eevee.android.data

import android.content.Context
import org.json.JSONObject
import java.io.File

data class StatusItem(val id: String, val ok: Boolean, val detail: String)

object StatusStore {
    private const val SU_PATH = "/data/data/com.spotify.music/files/eevee_status.json"

    fun load(ctx: Context): List<StatusItem> {
        val raw = readAny(ctx) ?: return emptyList()
        return runCatching {
            val arr = JSONObject(raw).getJSONArray("items")
            (0 until arr.length()).map {
                val o = arr.getJSONObject(it)
                StatusItem(o.getString("id"), o.getBoolean("ok"), o.getString("detail"))
            }
        }.getOrDefault(emptyList())
    }

    private fun readAny(ctx: Context): String? {
        val candidates = listOf(
            "/sdcard/Download/eevee_status.json",
            File(ctx.getExternalFilesDir(null), "status.json").absolutePath,
            SU_PATH,
        )
        for (p in candidates) {
            val t = runCatching { File(p).takeIf { it.canRead() }?.readText() }.getOrNull()
            if (!t.isNullOrBlank()) return t
        }
        return runCatching {
            val proc = ProcessBuilder("su", "-c", "cat $SU_PATH")
                .redirectErrorStream(true).start()
            val out = proc.inputStream.bufferedReader().readText()
            proc.waitFor()
            out.takeIf { it.trimStart().startsWith("{") }
        }.getOrNull()
    }

    val labels = linkedMapOf(
        "premium" to "Premium 偽装 (ProductState)",
        "ads" to "広告・アップセル除去",
        "track_rows" to "アーティストの曲行表示",
        "quality" to "高音質の選択解放",
        "plan_line" to "プラン行への状態表示",
        "settings_entry" to "設定行の注入",
    )
}
