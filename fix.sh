#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# 失敗しても戻せるよう、実行前の状態にタグを打つ
git tag -f pre-fix

# ---------- 不要な Zygisk 版を削除 ----------
rm -rf module scripts/preflight.sh

mkdir -p app/src/main/res/values scripts

# ---------- スコープ推奨 ----------
cat > app/src/main/res/values/arrays.xml <<'EEVEE_EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <string-array name="xposed_scope">
        <item>com.spotify.music</item>
    </string-array>
</resources>
EEVEE_EOF

# ---------- Manifest ----------
cat > app/src/main/AndroidManifest.xml <<'EEVEE_EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE"
        android:maxSdkVersion="32" />
    <application
        android:label="@string/app_name"
        android:icon="@mipmap/ic_launcher"
        android:theme="@style/Theme.Eevee">
        <meta-data android:name="xposedmodule" android:value="true" />
        <meta-data android:name="xposeddescription"
            android:value="Spotify を Premium 相当にする (Vector / LSPosed)" />
        <meta-data android:name="xposedminversion" android:value="93" />
        <meta-data android:name="xposedscope" android:resource="@array/xposed_scope" />
        <activity android:name=".MainActivity" android:exported="true">
            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>
        </activity>
        <activity android:name=".ui.SettingsActivity" android:exported="true" />
    </application>
</manifest>
EEVEE_EOF

# ---------- StatusStore ----------
cat > app/src/main/java/com/eevee/android/data/StatusStore.kt <<'EEVEE_EOF'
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
EEVEE_EOF

# ---------- HookEntry ----------
cat > app/src/main/java/com/eevee/android/xposed/HookEntry.kt <<'EEVEE_EOF'
package com.eevee.android.xposed

import android.content.Intent
import android.content.res.Resources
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
import org.json.JSONObject
import java.io.File
import java.lang.reflect.Method
import java.util.Collections
import java.util.concurrent.ConcurrentHashMap

/**
 * Vector / LSPosed 用エントリ。
 * クラス名を正規表現で監視し、見つかった時点で 0 引数 boolean を総なめして潰す。
 * 名前固定フックをやめたので Spotify のバージョン差に耐える。
 */
class HookEntry : IXposedHookLoadPackage {

    private val results = linkedMapOf<String, Pair<Boolean, String>>()
    private val seen = Collections.newSetFromMap(ConcurrentHashMap<Class<*>, Boolean>())
    private val planIds = ConcurrentHashMap<Int, Boolean>()

    override fun handleLoadPackage(lpparam: XC_LoadPackage.LoadPackageParam) {
        if (lpparam.packageName != TARGET) return
        if (lpparam.processName != lpparam.packageName) return

        if (File(OFF_FILE).exists()) {
            mark("premium", false, "kill switch (/sdcard/Download/eevee_off)")
            return
        }

        val cl = lpparam.classLoader
        runCatching {
            watch()
            scanStatic(cl)
            if (on("plan_line")) planLine()
            if (on("settings_entry")) settingsEntry(cl)
        }.onFailure { XposedBridge.log("eevee: fatal ${it.message}") }

        flush()
    }

    // ---------- クラス監視 ----------

    private val fastKeys = listOf("Product", "AdRules", "Premium", "TrackRows", "AudioQuality", "AdsRules")
    private val targetName = Regex("(ProductState|ProductUtils|PremiumUtils|AdRules|AdsRules|TrackRowsPolicy|AudioQuality)")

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

    /** 起動時点で既にロード済みの候補を先に処理する。 */
    private fun scanStatic(cl: ClassLoader) {
        for (n in listOf(
            "com.spotify.player.model.ProductState",
            "com.spotify.music.ads.AdRules",
            "com.spotify.music.features.ads.AdRules",
        )) {
            val c = runCatching { XposedHelpers.findClass(n, cl) }.getOrNull() ?: continue
            if (seen.add(c)) runCatching { apply(c) }
        }
    }

    private fun apply(c: Class<*>) {
        val n = c.name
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
        }
    }

    // ---------- boolean 総なめ ----------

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

    // ---------- プラン行 / 設定行 ----------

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

    private fun settingsEntry(cl: ClassLoader) {
        val ok = runCatching {
            XposedHelpers.findAndHookMethod(
                "androidx.preference.PreferenceFragmentCompat", cl,
                "onCreatePreferences", Bundle::class.java, String::class.java,
                object : XC_MethodHook() {
                    override fun afterHookedMethod(p: MethodHookParam) {
                        runCatching { inject(p.thisObject as PreferenceFragmentCompat) }
                            .onFailure { XposedBridge.log("eevee: inject ${it.message}") }
                    }
                }
            )
        }.isSuccess
        mark("settings_entry", ok, if (ok) "hook 登録" else "フック失敗")
    }

    private fun inject(fragment: PreferenceFragmentCompat) {
        val ctx = fragment.requireContext()
        val screen = fragment.preferenceScreen
            ?: return mark("settings_entry", false, "PreferenceScreen 不在")
        val pref = Preference(ctx).apply {
            title = "EeveeSpotify for Android"
            summary = "Premium 偽装 / 広告除去 / 動作状態"
            key = "eevee_settings_entry"
            intent = Intent()
                .setClassName("com.eevee.android", "com.eevee.android.ui.SettingsActivity")
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        val added = runCatching { screen.addPreference(pref) }.getOrDefault(false)
        mark("settings_entry", added, if (added) "設定に項目を注入" else "addPreference 失敗")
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

# ---------- SettingsActivity (再開時に再読込) ----------
python3 - <<'PY_EOF'
import re, pathlib
p = pathlib.Path("app/src/main/java/com/eevee/android/ui/SettingsActivity.kt")
s = p.read_text()
if "onResume" not in s:
    s = s.replace(
        "    inner class Adapter",
        """    override fun onResume() {
        super.onResume()
        items = StatusStore.load(this)
        (findViewById<RecyclerView>(R.id.list).adapter)?.notifyDataSetChanged()
    }

    inner class Adapter""",
        1,
    )
    p.write_text(s)
    print("SettingsActivity: onResume 追加")
PY_EOF

# ---------- 戻し用スクリプト ----------
cat > scripts/snap.sh <<'EEVEE_EOF'
#!/usr/bin/env bash
# 現状を known-good として保存する
set -euo pipefail
cd "$(dirname "$0")/.."
git add -A && git commit -m "snapshot $(date +%s)" || true
git tag -f known-good
git push -f origin known-good
echo "known-good を更新した"
EEVEE_EOF

cat > scripts/undo.sh <<'EEVEE_EOF'
#!/usr/bin/env bash
# 引数なしで pre-fix まで、引数ありでそのタグまで戻す
set -euo pipefail
cd "$(dirname "$0")/.."
TAG="${1:-pre-fix}"
git fetch --tags --force
git reset --hard "$TAG"
git clean -fd
echo "$TAG に戻した。push するなら git push -f origin main"
EEVEE_EOF

cat > scripts/dev.sh <<'EEVEE_EOF'
#!/usr/bin/env bash
# CI を使わずにローカルでビルドして実機に入れる
set -euo pipefail
cd "$(dirname "$0")/.."
./gradlew :app:assembleDebug --no-daemon
adb install -r -d app/build/outputs/apk/debug/app-debug.apk
adb shell am force-stop com.spotify.music
echo "再インストール済み。Spotify を起動して確認"
EEVEE_EOF

chmod +x scripts/*.sh

# ---------- README ----------
cat > README.md <<'EEVEE_EOF'
# EeveeSpotify for Android

Spotify (com.spotify.music) を Xposed で hook する。
EeveeSpotify (iOS) の DynamicPremium を Android の ProductState に置き換えた実装。

Vector / LSPosed 用の Xposed モジュール。

## ビルド
- CI: Actions の build を実行
- ローカル: `bash scripts/dev.sh`

## インストール
1. app-debug.apk をインストール
2. Vector でモジュールを有効化（スコープの推奨欄に Spotify が出る）
3. Spotify を強制停止して起動
4. Spotify の設定内の項目、またはアプリ本体から状態を確認

## 一時停止 / 巻き戻し
- 全停止: `/sdcard/Download/eevee_off` を作って Spotify 再起動
- 個別停止: `/sdcard/Download/eevee_hooks.json` に `{"plan_line":false}` など
- リポジトリを戻す: `bash scripts/undo.sh`
- 現状を保存: `bash scripts/snap.sh`

## 状態ファイル
`/sdcard/Download/eevee_status.json`（フォールバックで Spotify の files 配下）

## 不可（サーバ側）
Lossless / Jam ホスト / AI DJ / Spotify Connect
EEVEE_EOF

# ---------- コミット ----------
git add -A
git commit -m "fix: 名前非依存フック / 状態ファイル経路 / スコープ推奨 / 巻き戻し手段" || true

cat <<'DONE'

完了しました。

次のどちらかを実行してください。
  bash scripts/dev.sh     … ローカルでビルドして実機へ
  git push                … CI にビルドさせる

確認は別ターミナルで:
  adb logcat -s Xposed | grep eevee

戻すときは:
  bash scripts/undo.sh
DONE