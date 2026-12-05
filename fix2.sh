#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
git tag -f pre-fix2

cat > app/src/main/java/com/eevee/android/xposed/HookEntry.kt <<'EEVEE_EOF'
package com.eevee.android.xposed

import android.content.Intent
import android.content.res.Resources
import android.os.Bundle
import de.robv.android.xposed.IXposedHookLoadPackage
import de.robv.android.xposed.XC_MethodHook
import de.robv.android.xposed.XC_MethodHook.MethodHookParam
import de.robv.android.xposed.XC_MethodReplacement
import de.robv.android.xposed.XposedBridge
import de.robv.android.xposed.XposedHelpers
import de.robv.android.xposed.callbacks.XC_LoadPackage
import org.json.JSONObject
import java.io.File
import java.lang.reflect.Method
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap

/**
 * Vector / LSPosed 用エントリ。
 * Spotify は分割 APK でクラスを別ローダに置くため、findClass ではなく
 * ClassLoader.loadClass を監視して「読み込まれた瞬間」にフックする。
 */
class HookEntry : IXposedHookLoadPackage {

    private val results = linkedMapOf<String, Pair<Boolean, String>>()
    private val seen = Collections.newSetFromMap(ConcurrentHashMap<Class<*>, Boolean>())
    private val planIds = ConcurrentHashMap<Int, Boolean>()
    private var isMain = false

    override fun handleLoadPackage(lpparam: XC_LoadPackage.LoadPackageParam) {
        if (lpparam.packageName != TARGET) return
        isMain = lpparam.processName == lpparam.packageName

        XposedBridge.log("eevee: load ${lpparam.processName} v${lpparam.appInfo?.versionName}")

        if (File(OFF_FILE).exists()) {
            mark("premium", false, "kill switch")
            return
        }

        runCatching {
            watch()
            if (on("plan_line")) planLine()
            if (on("settings_entry")) watchSettings()
        }.onFailure { XposedBridge.log("eevee: fatal ${it.message}") }
    }

    // ---------- クラス監視 ----------

    private val fastKeys = listOf("Product", "AdRules", "Premium", "TrackRows", "AudioQuality", "AdsRules", "Preference")
    private val targetName = Regex(
        "(ProductState|ProductUtils|PremiumUtils|AdRules|AdsRules|TrackRowsPolicy|AudioQuality|PreferenceFragmentCompat)"
    )

    private fun watch() {
        XposedBridge.hookAllMethods(
            ClassLoader::class.java, "loadClass",
            object : XC_MethodHook() {
                override fun afterHookedMethod(p: MethodHookParam) {
                    val c = p.result as? Class<*> ?: return
                    val n = c.name
                    if (fastKeys.none { n.contains(it) }) return
                    if (!targetName.containsMatchIn(n)) return
                    if (!seen.add(c)) return
                    runCatching { apply(c) }.onFailure { XposedBridge.log("eevee: apply $n ${it.message}") }
                }
            }
        )
    }

    private fun watchSettings() {
        // 既にロード済みなら即フック（通常は未ロードなので loadClass 監視側が拾う）
        for (n in listOf(
            "androidx.preference.PreferenceFragmentCompat",
            "com.spotify.music.ads.AdRules",
            "com.spotify.player.model.ProductState",
        )) {
            val c = runCatching { XposedHelpers.findClass(n, javaClass.classLoader) }.getOrNull() ?: continue
            if (seen.add(c)) runCatching { apply(c) }
        }
    }

    private fun apply(c: Class<*>) {
        val n = c.name
        XposedBridge.log("eevee: apply $n")
        when {
            n.contains("AdRules") || n.contains("AdsRules") -> {
                if (!on("ads")) return
                val ok = hookBooleans(c, AD_KEYS, false)
                mark("ads", ok >= 2, if (ok >= 2) "広告フラグ $ok 件" else "フック不足 ($ok)")
            }
            n.contains("ProductState") || n.contains("PremiumUtils") || n.contains("ProductUtils") -> {
                if (!on("premium")) return
                val ok = hookBooleans(c, null, true) + hookPlanStrings(c)
                mark("premium", ok >= 3, if (ok >= 3) "ProductState 偽装 $ok 件" else "フック不足 ($ok)")
            }
            n.contains("TrackRowsPolicy") -> {
                if (!on("track_rows")) return
                val ok = hookBooleans(c, ENABLED_KEYS, true)
                mark("track_rows", ok > 0, if (ok > 0) "曲行表示 ON" else "フック不足")
            }
            n.contains("AudioQuality") -> {
                if (!on("quality")) return
                val ok = hookBooleans(c, ENABLED_KEYS, true)
                mark("quality", ok > 0, if (ok > 0) "高音質を解放" else "フック不足")
            }
            n.endsWith("PreferenceFragmentCompat") -> {
                if (!on("settings_entry")) return
                hookSettings(c)
            }
        }
    }

    private fun hookBooleans(c: Class<*>, names: List<String>?, value: Boolean): Int {
        var n = 0
        for (m in c.declaredMethods) {
            if (m.returnType != Boolean::class.javaPrimitiveType) continue
            if (m.parameterTypes.isNotEmpty()) continue
            val name = m.name.lowercase()
            val v = if (names != null) {
                if (names.any { name.contains(it) }) value else null
            } else when {
                FORCE_FALSE.any { name.contains(it) } -> false
                FORCE_TRUE.any { name.contains(it) } -> true
                else -> null
            } ?: continue
            if (hookBool(m, v)) n++
        }
        return n
    }

    private fun hookBool(m: Method, v: Boolean): Boolean = runCatching {
        m.isAccessible = true
        XposedBridge.hookMethod(m, object : XC_MethodReplacement() {
            override fun replaceHookedMethod(p: MethodHookParam): Any = v
        })
    }.isSuccess

    private fun hookPlanStrings(c: Class<*>): Int {
        var n = 0
        for (m in c.declaredMethods) {
            if (m.returnType != String::class.java) continue
            if (m.parameterTypes.isNotEmpty()) continue
            val name = m.name.lowercase()
            if (!name.contains("plan") && !name.contains("product")) continue
            val ok = runCatching {
                m.isAccessible = true
                XposedBridge.hookMethod(m, object : XC_MethodHook() {
                    override fun afterHookedMethod(p: MethodHookParam) { p.result = "premium" }
                })
            }.isSuccess
            if (ok) n++
        }
        return n
    }

    // ---------- 設定行 ----------

    private fun hookSettings(c: Class<*>) {
        val m = c.declaredMethods.firstOrNull {
            it.name == "onCreatePreferences" && it.parameterTypes.size == 2 &&
                it.parameterTypes[0] == Bundle::class.java &&
                it.parameterTypes[1] == String::class.java
        } ?: run { mark("settings_entry", false, "onCreatePreferences 不在"); return }

        val ok = runCatching {
            XposedBridge.hookMethod(m, object : XC_MethodHook() {
                override fun afterHookedMethod(p: MethodHookParam) {
                    runCatching { inject(p.thisObject) }
                        .onFailure { XposedBridge.log("eevee: inject ${it.message}") }
                }
            })
        }.isSuccess
        mark("settings_entry", ok, if (ok) "hook 登録" else "フック失敗")
    }

    /** 別クラスローダの型を cast せず、全部リフレクションで扱う。 */
    private fun inject(fragment: Any) {
        val ctx = runCatching { XposedHelpers.callMethod(fragment, "requireContext") }.getOrNull()
            ?: return mark("settings_entry", false, "context 不在")
        val screen = runCatching { XposedHelpers.callMethod(fragment, "getPreferenceScreen") }.getOrNull()
            ?: return mark("settings_entry", false, "PreferenceScreen 不在")

        val prefCls = runCatching {
            XposedHelpers.findClass("androidx.preference.Preference", fragment.javaClass.classLoader)
        }.getOrNull() ?: return mark("settings_entry", false, "Preference 不在")

        val pref = runCatching { XposedHelpers.newInstance(prefCls, ctx) }.getOrNull()
            ?: return mark("settings_entry", false, "Preference 生成失敗")

        runCatching {
            XposedHelpers.callMethod(pref, "setTitle", "EeveeSpotify for Android")
            XposedHelpers.callMethod(pref, "setSummary", "Premium 偽装 / 広告除去 / 動作状態")
            XposedHelpers.callMethod(pref, "setKey", "eevee_settings_entry")
            val i = Intent()
                .setClassName("com.eevee.android", "com.eevee.android.ui.SettingsActivity")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            XposedHelpers.callMethod(pref, "setIntent", i)
        }

        val added = runCatching {
            XposedHelpers.callMethod(screen, "addPreference", pref) as Boolean
        }.getOrDefault(false)
        mark("settings_entry", added, if (added) "設定に項目を注入" else "addPreference 失敗")
    }

    // ---------- プラン行 ----------

    private fun planLine() {
        var ok = 0
        for (name in listOf("getString", "getText")) {
            val done = runCatching {
                XposedHelpers.findAndHookMethod(
                    Resources::class.java, name, Int::class.javaPrimitiveType,
                    object : XC_MethodHook() {
                        override fun afterHookedMethod(p: MethodHookParam) {
                            val id = p.args[0] as Int
                            if (isPlanId(p.thisObject as Resources, id)) p.result = statusLine()
                        }
                    }
                )
            }.isSuccess
            if (done) ok++
        }
        mark("plan_line", ok > 0, if (ok > 0) "プラン行を差し替え" else "hook 失敗")
    }

    private fun isPlanId(res: Resources, id: Int): Boolean =
        planIds.getOrPut(id) {
            val leaf = runCatching { res.getResourceName(id) }.getOrNull()?.substringAfterLast('/')
                ?: return@getOrPut false
            leaf.contains("plan") &&
                (leaf.endsWith("_name") || leaf.endsWith("_title") || leaf.endsWith("_label"))
        }

    private fun statusLine(): String {
        val on = results.filterValues { it.first }.keys.filter { it != "settings_entry" }
        return "spo — 有効: " + if (on.isEmpty()) "なし" else on.joinToString(", ")
    }

    // ---------- ユーティリティ ----------

    private fun on(id: String): Boolean =
        runCatching { JSONObject(File(FLAG_FILE).readText()).optBoolean(id, true) }.getOrDefault(true)

    private fun mark(id: String, ok: Boolean, detail: String) {
        results[id] = ok to detail
        XposedBridge.log("eevee: $id ok=$ok $detail")
        runCatching { flush() }
    }

    private fun flush() {
        if (!isMain) return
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
                val f = File(path)
                f.parentFile?.mkdirs()
                f.writeText(json)
            }.onFailure { XposedBridge.log("eevee: write $path ${it.message}") }
        }
    }

    private companion object {
        const val TARGET = "com.spotify.music"
        const val FLAG_FILE = "/sdcard/Download/eevee_hooks.json"
        const val OFF_FILE = "/sdcard/Download/eevee_off"

        val OUTPUTS = listOf(
            "/sdcard/Download/eevee_status.json",
            "/data/data/com.spotify.music/files/eevee_status.json",
        )
        val FORCE_FALSE = listOf("free", "ads", "advert", "sponsored", "marquee", "leavebehind")
        val FORCE_TRUE = listOf(
            "premium", "unrestricted", "ondemand", "on_demand", "offline",
            "download", "shuffle", "available", "enabled", "allowed"
        )
        val AD_KEYS = listOf("enabled", "ads", "advert", "sponsored", "marquee", "leavebehind")
        val ENABLED_KEYS = listOf("enabled", "available", "can", "show", "allowed")
    }
}
EEVEE_EOF

git add -A
git commit -m "fix: 分割APKのクラスローダ追従 / 設定フックのリフレクション化 / プロセス対応" || true
echo "完了。bash scripts/dev.sh でビルドして再ログを取ってください"