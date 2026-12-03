package com.eevee.android.xposed

import android.content.Intent
import android.os.Bundle
import androidx.preference.Preference
import androidx.preference.PreferenceFragmentCompat
import de.robv.android.xposed.IXposedHookLoadPackage
import de.robv.android.xposed.XC_MethodHook
import de.robv.android.xposed.XC_MethodHook.MethodHookParam
import de.robv.android.xposed.XC_MethodReplacement
import de.robv.android.xposed.XposedBridge
import de.robv.android.xposed.XposedHelpers
import de.robv.android.xposed.callbacks.XC_LoadPackage
import java.io.File

/**
 * Vector / LSPosed 用エントリ。
 * すべて「boolean を定数に差し替える」フックなので XC_MethodReplacement で足りる。
 */
class HookEntry : IXposedHookLoadPackage {

    private val results = linkedMapOf<String, Pair<Boolean, String>>()

    override fun handleLoadPackage(lpparam: XC_LoadPackage.LoadPackageParam) {
        if (lpparam.packageName != TARGET) return
        if (lpparam.processName != lpparam.packageName) return

        val cl = lpparam.classLoader
        runCatching {
            premium(cl)
            ads(cl)
            trackRows(cl)
            quality(cl)
            settingsEntry(cl)
        }.onFailure { XposedBridge.log("eevee: fatal ${it.message}") }

        flush()
    }

    // ---------- 各フック ----------

    private fun premium(cl: ClassLoader) {
        var ok = 0
        for (m in listOf(
            "isPremium", "isProductPremium", "isUnrestricted",
            "isShuffleEnabled", "isOnDemandEnabled", "isOfflineEnabled", "isDownloadEnabled"
        )) if (const(cl, "com.spotify.player.model.ProductState", m, true)) ok++
        for (m in listOf("isFree", "isAdsEnabled"))
            if (const(cl, "com.spotify.player.model.ProductState", m, false)) ok++
        if (const(cl, "com.spotify.music.premium.PremiumUtils", "isPremium", true)) ok++

        mark("premium", ok >= 6, if (ok >= 6) "ProductState = premium" else "フック不足 ($ok)")
    }

    private fun ads(cl: ClassLoader) {
        var ok = 0
        for (m in listOf(
            "isAdsEnabled", "isAudioAdsEnabled", "isDisplayAdsEnabled",
            "isSponsoredPlaylistEnabled", "isMarqueeEnabled", "isLeaveBehindEnabled"
        )) if (const(cl, "com.spotify.music.ads.AdRules", m, false)) ok++

        mark("ads", ok >= 3, if (ok >= 3) "広告フラグ無効化" else "フック不足 ($ok)")
    }

    private fun trackRows(cl: ClassLoader) {
        var ok = 0
        for (cls in listOf(
            "com.spotify.music.features.artist.TrackRowsPolicy",
            "com.spotify.music.features.artisthub.TrackRowsPolicy"
        )) for (m in listOf("isEnabled", "isTrackRowsEnabled", "canShowTrackRows"))
            if (const(cl, cls, m, true)) ok++

        mark("track_rows", ok > 0, if (ok > 0) "曲行表示 ON" else "フック不足")
    }

    private fun quality(cl: ClassLoader) {
        var ok = 0
        for (m in listOf("isVeryHighAvailable", "isHighAvailable", "isLosslessAvailable"))
            if (const(cl, "com.spotify.player.model.AudioQuality", m, true)) ok++

        mark("quality", ok > 0, if (ok > 0) "最高音質を選択可能" else "フック不足")
    }

    private fun settingsEntry(cl: ClassLoader) {
        val ok = runCatching {
            XposedHelpers.findAndHookMethod(
                "androidx.preference.PreferenceFragmentCompat", cl,
                "onCreatePreferences", Bundle::class.java, String::class.java,
                object : XC_MethodHook() {
                    override fun afterHookedMethod(param: MethodHookParam) {
                        runCatching { inject(param.thisObject as PreferenceFragmentCompat) }
                            .onFailure { XposedBridge.log("eevee: inject ${it.message}") }
                    }
                }
            )
        }.isSuccess

        mark("settings_entry", ok, if (ok) "設定行フック登録" else "フック失敗")
    }

    private fun inject(fragment: PreferenceFragmentCompat) {
        val ctx = fragment.requireContext()
        val screen = fragment.preferenceScreen ?: return

        val pref = Preference(ctx).apply {
            title = "EeveeSpotify for Android"
            summary = "Premium 偽装 / 広告除去 / 動作状態"
            key = "eevee_settings_entry"
            intent = Intent()
                .setClassName("com.eevee.android", "com.eevee.android.ui.SettingsActivity")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        screen.addPreference(pref)
        mark("settings_entry", true, "設定に項目を注入")
    }

    // ---------- ユーティリティ ----------

    private fun const(cl: ClassLoader, cls: String, method: String, value: Boolean): Boolean =
        runCatching {
            XposedHelpers.findAndHookMethod(cls, cl, method, object : XC_MethodReplacement() {
                override fun replaceHookedMethod(param: MethodHookParam): Any = value
            })
        }.onFailure { XposedBridge.log("eevee: miss $cls#$method ${it.message}") }.isSuccess

    private fun mark(id: String, ok: Boolean, detail: String) {
        results[id] = ok to detail
        XposedBridge.log("eevee: $id ok=$ok $detail")
    }

    /** 状態をファイルに落とす。UI 側がこれを読む。 */
    private fun flush() {
        val json = buildString {
            append("{\"active\":true,\"items\":[")
            results.entries.forEachIndexed { i, (id, v) ->
                if (i > 0) append(',')
                append("{\"id\":\"$id\",\"ok\":${v.first},\"detail\":\"${v.second}\"}")
            }
            append("]}")
        }
        for (path in OUTPUTS) {
            runCatching {
                File(path).parentFile?.mkdirs()
                File(path).writeText(json)
            }.onFailure { XposedBridge.log("eevee: write $path ${it.message}") }
        }
    }

    private companion object {
        const val TARGET = "com.spotify.music"
        val OUTPUTS = listOf(
            "/data/local/tmp/eevee_status.json",
            "/storage/emulated/0/Android/data/com.eevee.android/files/status.json"
        )
    }
}
