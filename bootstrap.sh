#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

# ---------- ディレクトリ ----------
mkdir -p .github/workflows gradle/wrapper scripts \
  app/src/main/assets app/src/main/java/com/eevee/android/data \
  app/src/main/java/com/eevee/android/ui \
  app/src/main/res/layout app/src/main/res/values \
  app/src/main/res/drawable app/src/main/res/mipmap-anydpi-v26 \
  module/src/main/cpp/util module/src/main/cpp/hooks \
  module/src/main/zygisk third_party

# ---------- ルート ----------
cat > settings.gradle.kts <<'EEVEE_EOF'
pluginManagement { repositories { google(); mavenCentral(); gradlePluginPortal() } }
dependencyResolutionManagement { repositories { google(); mavenCentral() } }
rootProject.name = "eevee-android"
include(":app", ":module")
EEVEE_EOF

cat > build.gradle.kts <<'EEVEE_EOF'
plugins {
    id("com.android.application") version "8.5.2" apply false
    id("com.android.library") version "8.5.2" apply false
    id("org.jetbrains.kotlin.android") version "1.9.24" apply false
}
EEVEE_EOF

cat > gradle.properties <<'EEVEE_EOF'
org.gradle.jvmargs=-Xmx2048m
android.useAndroidX=true
android.nonTransitiveRClass=true
kotlin.code.style=official
EEVEE_EOF

cat > gradle/wrapper/gradle-wrapper.properties <<'EEVEE_EOF'
distributionBase=GRADLE_USER_HOME
distributionPath=wrapper/dists
distributionUrl=https\://services.gradle.org/distributions/gradle-8.7-bin.zip
zipStoreBase=GRADLE_USER_HOME
zipStorePath=wrapper/dists
EEVEE_EOF

cat > .gitignore <<'EEVEE_EOF'
.gradle/
build/
.cxx/
local.properties
*.iml
.idea/
out/
EeveeAndroid.zip
third_party/arthook
EEVEE_EOF

if curl -fsSL https://www.gnu.org/licenses/gpl-3.0.txt -o LICENSE 2>/dev/null; then
  echo "LICENSE: GPL-3.0 を取得"
else
  printf 'GPL-3.0\n' > LICENSE
fi

cat > README.md <<'EEVEE_EOF'
# EeveeSpotify for Android

Spotify (com.spotify.music) を Zygisk で hook し、Premium 相当の状態にする KernelSU / Zygisk Next 用モジュール。
EeveeSpotify (iOS) の DynamicPremium を Android の ProductState に置き換えた実装。

## ビルド
Actions の build を実行。ArtHook は固定リビジョンで取得し、arm64-v8a 向けにビルドする。生成物は Release に APK と zip。

## インストール
1. app-release.apk をインストール
2. EeveeAndroid.zip をフラッシュ
3. Spotify 再起動 → 設定内の項目で状態確認

## 不可（サーバ側）
Lossless / Jam ホスト / AI DJ / Spotify Connect
EEVEE_EOF

# ---------- app ----------
cat > app/build.gradle.kts <<'EEVEE_EOF'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.eevee.android"
    compileSdk = 34
    defaultConfig {
        applicationId = "com.eevee.android"
        minSdk = 26
        targetSdk = 34
        versionCode = 1
        versionName = "1.0.0"
    }
    buildTypes { release { isMinifyEnabled = false } }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions { jvmTarget = "17" }
}

dependencies {
    implementation("androidx.appcompat:appcompat:1.7.0")
    implementation("androidx.recyclerview:recyclerview:1.3.2")
}
EEVEE_EOF

cat > app/src/main/AndroidManifest.xml <<'EEVEE_EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:label="@string/app_name"
        android:icon="@mipmap/ic_launcher"
        android:theme="@style/Theme.Eevee">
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

cat > app/src/main/res/values/strings.xml <<'EEVEE_EOF'
<resources>
    <string name="app_name">EeveeSpotify</string>
</resources>
EEVEE_EOF

cat > app/src/main/res/values/themes.xml <<'EEVEE_EOF'
<resources>
    <style name="Theme.Eevee" parent="Theme.AppCompat.DayNight.NoActionBar" />
</resources>
EEVEE_EOF

cat > app/src/main/res/drawable/ic_ok.xml <<'EEVEE_EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#1DB954"
        android:pathData="M9,16.2l-3.5,-3.5l-1.4,1.4L9,19L21,7l-1.4,-1.4z" />
</vector>
EEVEE_EOF

cat > app/src/main/res/drawable/ic_ng.xml <<'EEVEE_EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp" android:height="24dp"
    android:viewportWidth="24" android:viewportHeight="24">
    <path android:fillColor="#888888"
        android:pathData="M19,6.41L17.59,5L12,10.59L6.41,5L5,6.41L10.59,12L5,17.59L6.41,19L12,13.41L17.59,19L19,17.59L13.41,12z" />
</vector>
EEVEE_EOF

cat > app/src/main/res/drawable/ic_launcher_fg.xml <<'EEVEE_EOF'
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp" android:height="108dp"
    android:viewportWidth="108" android:viewportHeight="108">
    <path android:fillColor="#1DB954"
        android:pathData="M54,26a28,28 0 1,0 0,56a28,28 0 1,0 0,-56z" />
</vector>
EEVEE_EOF

cat > app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml <<'EEVEE_EOF'
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@android:color/black" />
    <foreground android:drawable="@drawable/ic_launcher_fg" />
</adaptive-icon>
EEVEE_EOF

cat > app/src/main/res/layout/activity_main.xml <<'EEVEE_EOF'
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:orientation="vertical" android:padding="24dp"
    android:gravity="center"
    android:layout_width="match_parent" android:layout_height="match_parent">
    <TextView android:text="@string/app_name" android:textSize="22sp"
        android:textStyle="bold"
        android:layout_width="wrap_content" android:layout_height="wrap_content" />
    <TextView android:text="モジュールを有効化して Spotify を起動してください。設定内に状態画面が追加されます。"
        android:gravity="center" android:layout_marginTop="12dp"
        android:layout_width="match_parent" android:layout_height="wrap_content" />
    <Button android:id="@+id/open" android:text="状態を開く"
        android:layout_marginTop="24dp"
        android:layout_width="wrap_content" android:layout_height="wrap_content" />
</LinearLayout>
EEVEE_EOF

cat > app/src/main/res/layout/activity_settings.xml <<'EEVEE_EOF'
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:orientation="vertical" android:padding="16dp"
    android:layout_width="match_parent" android:layout_height="match_parent">
    <TextView android:text="EeveeSpotify for Android"
        android:textSize="20sp" android:textStyle="bold"
        android:layout_width="wrap_content" android:layout_height="wrap_content" />
    <TextView android:text="モジュールの適用状態（Spotify 起動で更新）"
        android:textSize="12sp" android:alpha="0.6"
        android:layout_width="wrap_content" android:layout_height="wrap_content" />
    <androidx.recyclerview.widget.RecyclerView android:id="@+id/list"
        android:layout_marginTop="12dp"
        android:layout_width="match_parent" android:layout_height="0dp"
        android:layout_weight="1" />
</LinearLayout>
EEVEE_EOF

cat > app/src/main/res/layout/item_status.xml <<'EEVEE_EOF'
<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android"
    android:orientation="horizontal" android:padding="12dp"
    android:gravity="center_vertical"
    android:layout_width="match_parent" android:layout_height="wrap_content">
    <ImageView android:id="@+id/check"
        android:layout_width="24dp" android:layout_height="24dp" />
    <LinearLayout android:orientation="vertical" android:layout_marginStart="12dp"
        android:layout_width="0dp" android:layout_weight="1"
        android:layout_height="wrap_content">
        <TextView android:id="@+id/title" android:textSize="15sp"
            android:layout_width="wrap_content" android:layout_height="wrap_content" />
        <TextView android:id="@+id/detail" android:textSize="12sp" android:alpha="0.6"
            android:layout_width="wrap_content" android:layout_height="wrap_content" />
    </LinearLayout>
</LinearLayout>
EEVEE_EOF

cat > app/src/main/assets/status.json <<'EEVEE_EOF'
{"active":false,"items":[]}
EEVEE_EOF

cat > app/src/main/java/com/eevee/android/MainActivity.kt <<'EEVEE_EOF'
package com.eevee.android

import android.content.Intent
import android.os.Bundle
import android.widget.Button
import androidx.appcompat.app.AppCompatActivity
import com.eevee.android.ui.SettingsActivity

class MainActivity : AppCompatActivity() {
    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        setContentView(R.layout.activity_main)
        findViewById<Button>(R.id.open).setOnClickListener {
            startActivity(Intent(this, SettingsActivity::class.java))
        }
    }
}
EEVEE_EOF

cat > app/src/main/java/com/eevee/android/data/StatusStore.kt <<'EEVEE_EOF'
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
EEVEE_EOF

cat > app/src/main/java/com/eevee/android/ui/SettingsActivity.kt <<'EEVEE_EOF'
package com.eevee.android.ui

import android.os.Bundle
import android.view.View
import android.view.ViewGroup
import android.widget.ImageView
import android.widget.TextView
import androidx.appcompat.app.AppCompatActivity
import androidx.recyclerview.widget.LinearLayoutManager
import androidx.recyclerview.widget.RecyclerView
import com.eevee.android.R
import com.eevee.android.data.StatusItem
import com.eevee.android.data.StatusStore

class SettingsActivity : AppCompatActivity() {
    private var items: List<StatusItem> = emptyList()

    override fun onCreate(s: Bundle?) {
        super.onCreate(s)
        setContentView(R.layout.activity_settings)
        items = StatusStore.load(this)
        findViewById<RecyclerView>(R.id.list).apply {
            layoutManager = LinearLayoutManager(this@SettingsActivity)
            adapter = Adapter()
        }
    }

    inner class Adapter : RecyclerView.Adapter<VH>() {
        override fun onCreateViewHolder(p: ViewGroup, v: Int) =
            VH(layoutInflater.inflate(R.layout.item_status, p, false))

        override fun getItemCount() = StatusStore.labels.size

        override fun onBindViewHolder(h: VH, pos: Int) {
            val (id, label) = StatusStore.labels.entries.elementAt(pos)
            val item = items.firstOrNull { it.id == id }
            h.title.text = label
            h.detail.text = item?.detail ?: "未適用"
            h.check.setImageResource(if (item?.ok == true) R.drawable.ic_ok else R.drawable.ic_ng)
        }
    }

    class VH(v: View) : RecyclerView.ViewHolder(v) {
        val title: TextView = v.findViewById(R.id.title)
        val detail: TextView = v.findViewById(R.id.detail)
        val check: ImageView = v.findViewById(R.id.check)
    }
}
EEVEE_EOF

# ---------- module ----------
cat > module/build.gradle.kts <<'EEVEE_EOF'
plugins { id("com.android.library") }

android {
    namespace = "com.eevee.android.module"
    compileSdk = 34
    ndkVersion = "26.1.10909125"
    defaultConfig {
        minSdk = 26
        externalNativeBuild {
            cmake {
                arguments += listOf("-DANDROID_STL=c++_static")
                abiFilters += listOf("arm64-v8a")
                cppFlags += "-std=c++20"
            }
        }
    }
    externalNativeBuild {
        cmake {
            path = file("src/main/cpp/CMakeLists.txt")
            version = "3.22.1"
        }
    }
    buildFeatures { buildConfig = false }
}
EEVEE_EOF

cat > module/src/main/cpp/CMakeLists.txt <<'EEVEE_EOF'
cmake_minimum_required(VERSION 3.22.1)
project(eeveeandroid CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

get_filename_component(ARTHOOK_DIR
    "${CMAKE_CURRENT_SOURCE_DIR}/../../../../third_party/arthook" ABSOLUTE)
if(NOT EXISTS "${ARTHOOK_DIR}/include/arthook/ArtHook.h")
    message(FATAL_ERROR "ArtHook が見つかりません: ${ARTHOOK_DIR}")
endif()

add_subdirectory("${ARTHOOK_DIR}" "${CMAKE_BINARY_DIR}/arthook")

add_library(eeveeandroid SHARED
    module.cpp
    util/log.cpp
    util/jni_util.cpp
    util/status.cpp
    hooks/product_state.cpp
    hooks/ads.cpp
    hooks/track_rows.cpp
    hooks/quality.cpp
    hooks/settings_entry.cpp)

target_include_directories(eeveeandroid PRIVATE "${CMAKE_CURRENT_SOURCE_DIR}")

target_link_libraries(eeveeandroid PRIVATE arthook::arthook log android)
target_compile_options(eeveeandroid PRIVATE -fvisibility=hidden -fno-exceptions -fno-rtti -O2)
EEVEE_EOF

cat > module/src/main/cpp/zygisk.hpp <<'EEVEE_EOF'
#pragma once
#include <jni.h>
#include <sys/types.h>
#include <cstdint>
#include <cstddef>

#define ZYGISK_API_VERSION 4

namespace zygisk {

struct Api;
struct AppSpecializeArgs;
struct ServerSpecializeArgs;

class ModuleBase {
public:
    virtual void onLoad(Api*, JNIEnv*) {}
    virtual void preAppSpecialize(AppSpecializeArgs*) {}
    virtual void postAppSpecialize(const AppSpecializeArgs*) {}
    virtual void preServerSpecialize(ServerSpecializeArgs*) {}
    virtual void postServerSpecialize(const ServerSpecializeArgs*) {}
    virtual ~ModuleBase() = default;
};

struct AppSpecializeArgs {
    jint &uid; jint &gid; jintArray &gids; jint &runtime_flags;
    jobjectArray &rlimits; jint &mount_external; jstring &se_info;
    jstring &nice_name; jstring &instruction_set; jstring &app_data_dir;

    jintArray *const fds_to_ignore = nullptr;
    jboolean *const is_child_zygote = nullptr;
    jboolean *const is_top_app = nullptr;
    jobjectArray *const pkg_data_info_list = nullptr;
    jobjectArray *const whitelisted_data_info_list = nullptr;
    jboolean *const mount_data_dirs = nullptr;
    jboolean *const mount_storage_dirs = nullptr;

    AppSpecializeArgs() = delete;
};

struct ServerSpecializeArgs {
    jint &uid; jint &gid; jintArray &gids; jint &runtime_flags;
    jobjectArray &rlimits; jint &mount_external; jstring &se_info;
    jstring &nice_name;
    jboolean *const is_system_server = nullptr;
    jboolean *const is_child_zygote = nullptr;
    jintArray *const fds_to_ignore = nullptr;
    jboolean *const mount_data_dirs = nullptr;
    jboolean *const mount_storage_dirs = nullptr;

    ServerSpecializeArgs() = delete;
};

enum class Option : int {
    FORCE_DENYLIST_UNMOUNT = 0,
    DLCLOSE_MODULE_LIBRARY = 1,
};

struct Api {
    int version;
    void (*registerModule)(Api*, ModuleBase*);
    void (*getModuleDir)(Api*, char*, size_t);
    uint32_t (*getFlags)(Api*);
    void (*setOption)(Api*, Option, bool);
    void (*hookJniNativeMethods)(Api*, const char*, JNINativeMethod*, int);
    void (*pltHookRegister)(Api*, const char*, const char*, void*, void**);
    void (*pltHookExclude)(Api*, const char*, const char*, void*);
    void (*pltHookCommit)(Api*);
    bool (*exemptFd)(Api*, int);
};

} // namespace zygisk

#define REGISTER_ZYGISK_MODULE(CLASS)                        \
    __attribute__((visibility("default")))                   \
    void zygisk_module_entry(zygisk::Api *api, JNIEnv *env) { \
        static CLASS module;                                 \
        module.onLoad(api, env);                             \
        api->registerModule(api, &module);                   \
    }
EEVEE_EOF

cat > module/src/main/cpp/util/arthook_compat.h <<'EEVEE_EOF'
#pragma once
#include <arthook/ArtHook.h>
#include "log.h"

namespace eevee::native_hook {
inline bool hook(JNIEnv* env, jclass clazz, jmethodID method, void* replacement, void** backup) {
    jobject reflected = env->ToReflectedMethod(clazz, method, JNI_FALSE);
    if (!reflected) {
        if (env->ExceptionCheck()) env->ExceptionClear();
        elog("ArtHook could not reflect target method");
        return false;
    }

    const arthook::Status result =
        arthook::HookReflected(env, reflected, replacement, backup);
    env->DeleteLocalRef(reflected);
    if (result != arthook::Status::kOk) {
        elog("ArtHook failed: %s", arthook::StatusToString(result));
        return false;
    }
    return true;
}
}
EEVEE_EOF

cat > module/src/main/cpp/util/log.h <<'EEVEE_EOF'
#pragma once
void elog(const char* fmt, ...) __attribute__((format(printf, 1, 2)));
EEVEE_EOF

cat > module/src/main/cpp/util/log.cpp <<'EEVEE_EOF'
#include "log.h"
#include <android/log.h>
#include <cstdarg>

void elog(const char* fmt, ...) {
    va_list ap; va_start(ap, fmt);
    __android_log_vprint(ANDROID_LOG_INFO, "EeveeAndroid", fmt, ap);
    va_end(ap);
}
EEVEE_EOF

cat > module/src/main/cpp/util/jni_util.h <<'EEVEE_EOF'
#pragma once
#include <jni.h>

void jni_util_init(JavaVM* vm);
JNIEnv* attach_thread();
void detach_thread();
EEVEE_EOF

cat > module/src/main/cpp/util/jni_util.cpp <<'EEVEE_EOF'
#include "jni_util.h"
#include <pthread.h>

static JavaVM* g_vm = nullptr;
static pthread_key_t g_key;
static pthread_once_t g_once = PTHREAD_ONCE_INIT;

static void detach_cb(void*) { if (g_vm) g_vm->DetachCurrentThread(); }
static void make_key() { pthread_key_create(&g_key, detach_cb); }

void jni_util_init(JavaVM* vm) { g_vm = vm; pthread_once(&g_once, make_key); }

JNIEnv* attach_thread() {
    void* cur = pthread_getspecific(g_key);
    if (cur) return static_cast<JNIEnv*>(cur);
    JNIEnv* env = nullptr;
    if (g_vm->GetEnv(reinterpret_cast<void**>(&env), JNI_VERSION_1_6) != JNI_OK) {
        if (g_vm->AttachCurrentThread(&env, nullptr) != JNI_OK) return nullptr;
    }
    pthread_setspecific(g_key, env);
    return env;
}

void detach_thread() {
    if (pthread_getspecific(g_key)) {
        g_vm->DetachCurrentThread();
        pthread_setspecific(g_key, nullptr);
    }
}
EEVEE_EOF

cat > module/src/main/cpp/util/status.h <<'EEVEE_EOF'
#pragma once
void status_reset();
void status_set(const char* id, bool ok, const char* detail);
void status_flush();
EEVEE_EOF

cat > module/src/main/cpp/util/status.cpp <<'EEVEE_EOF'
#include "status.h"
#include <cstdio>
#include <mutex>
#include <string>
#include <vector>

namespace {
struct Item { std::string id, detail; bool ok; };
std::mutex g_lock;
std::vector<Item> g_items;
const char* kPath =
    "/storage/emulated/0/Android/data/com.eevee.android/files/status.json";
}

void status_reset() { std::lock_guard l(g_lock); g_items.clear(); }

void status_set(const char* id, bool ok, const char* detail) {
    std::lock_guard l(g_lock);
    for (auto& i : g_items)
        if (i.id == id) { i.ok = ok; i.detail = detail; return; }
    g_items.push_back({id, detail, ok});
}

void status_flush() {
    std::lock_guard l(g_lock);
    FILE* f = fopen(kPath, "w");
    if (!f) return;
    fputs("{\"active\":true,\"items\":[", f);
    for (size_t n = 0; n < g_items.size(); ++n) {
        if (n) fputc(',', f);
        fprintf(f, "{\"id\":\"%s\",\"ok\":%s,\"detail\":\"%s\"}",
                g_items[n].id.c_str(), g_items[n].ok ? "true" : "false",
                g_items[n].detail.c_str());
    }
    fputs("]}", f);
    fclose(f);
}
EEVEE_EOF

cat > module/src/main/cpp/hooks/product_state.h <<'EEVEE_EOF'
#pragma once
#include <jni.h>
void hooks_product_state(JNIEnv* env);
EEVEE_EOF

cat > module/src/main/cpp/hooks/product_state.cpp <<'EEVEE_EOF'
#include "product_state.h"
#include "../util/jni_util.h"
#include "../util/log.h"
#include "../util/arthook_compat.h"
#include "../util/status.h"

namespace {
jboolean ret_true(JNIEnv*, jobject) { return JNI_TRUE; }
jboolean ret_false(JNIEnv*, jobject) { return JNI_FALSE; }

struct Target { const char* cls; const char* method; const char* sig; bool value; };
const Target kTargets[] = {
    {"com/spotify/player/model/ProductState", "isPremium",         "()Z", true},
    {"com/spotify/player/model/ProductState", "isProductPremium",  "()Z", true},
    {"com/spotify/player/model/ProductState", "isFree",            "()Z", false},
    {"com/spotify/player/model/ProductState", "isAdsEnabled",      "()Z", false},
    {"com/spotify/player/model/ProductState", "isUnrestricted",    "()Z", true},
    {"com/spotify/player/model/ProductState", "isShuffleEnabled",  "()Z", true},
    {"com/spotify/player/model/ProductState", "isOnDemandEnabled", "()Z", true},
    {"com/spotify/player/model/ProductState", "isOfflineEnabled",  "()Z", true},
    {"com/spotify/player/model/ProductState", "isDownloadEnabled", "()Z", true},
    {"com/spotify/music/premium/PremiumUtils", "isPremium",        "()Z", true},
    {"com/spotify/music/premium/PremiumUtils", "isAdsEnabled",     "()Z", false},
};
}

void hooks_product_state(JNIEnv*) {
    JNIEnv* e = attach_thread();
    if (!e) return;
    int installed = 0, missing = 0;
    for (const auto& t : kTargets) {
        jclass c = e->FindClass(t.cls);
        if (!c) { e->ExceptionClear(); ++missing; continue; }
        jmethodID m = e->GetMethodID(c, t.method, t.sig);
        if (!m) { e->ExceptionClear(); ++missing; continue; }
        void* orig = nullptr;
        if (eevee::native_hook::hook(
                e, c, m, reinterpret_cast<void*>(t.value ? ret_true : ret_false), &orig))
            ++installed;
    }
    elog("product_state: %d ok / %d missing", installed, missing);
    status_set("premium", installed >= 6,
               installed >= 6 ? "ProductState = premium" : "hook 不足");
}
EEVEE_EOF

cat > module/src/main/cpp/hooks/ads.h <<'EEVEE_EOF'
#pragma once
#include <jni.h>
void hooks_ads(JNIEnv* env);
EEVEE_EOF

cat > module/src/main/cpp/hooks/ads.cpp <<'EEVEE_EOF'
#include "ads.h"
#include "../util/jni_util.h"
#include "../util/arthook_compat.h"
#include "../util/status.h"

namespace {
jboolean ret_false(JNIEnv*, jobject) { return JNI_FALSE; }

struct T { const char* cls; const char* m; const char* s; };
const T kAds[] = {
    {"com/spotify/music/ads/AdRules", "isAdsEnabled",               "()Z"},
    {"com/spotify/music/ads/AdRules", "isAudioAdsEnabled",          "()Z"},
    {"com/spotify/music/ads/AdRules", "isDisplayAdsEnabled",        "()Z"},
    {"com/spotify/music/ads/AdRules", "isSponsoredPlaylistEnabled", "()Z"},
    {"com/spotify/music/ads/AdRules", "isMarqueeEnabled",           "()Z"},
    {"com/spotify/music/ads/AdRules", "isLeaveBehindEnabled",       "()Z"},
};
}

void hooks_ads(JNIEnv*) {
    JNIEnv* e = attach_thread();
    if (!e) return;
    int ok = 0;
    for (const auto& t : kAds) {
        jclass c = e->FindClass(t.cls);
        if (!c) { e->ExceptionClear(); continue; }
        jmethodID m = e->GetMethodID(c, t.m, t.s);
        if (!m) { e->ExceptionClear(); continue; }
        if (eevee::native_hook::hook(e, c, m, reinterpret_cast<void*>(ret_false), nullptr)) ++ok;
    }
    status_set("ads", ok >= 3, ok >= 3 ? "広告フラグ無効化" : "hook 不足");
}
EEVEE_EOF

cat > module/src/main/cpp/hooks/track_rows.h <<'EEVEE_EOF'
#pragma once
#include <jni.h>
void hooks_track_rows(JNIEnv* env);
EEVEE_EOF

cat > module/src/main/cpp/hooks/track_rows.cpp <<'EEVEE_EOF'
#include "track_rows.h"
#include "../util/jni_util.h"
#include "../util/arthook_compat.h"
#include "../util/status.h"

namespace { jboolean ret_true(JNIEnv*, jobject) { return JNI_TRUE; } }

void hooks_track_rows(JNIEnv*) {
    JNIEnv* e = attach_thread();
    if (!e) return;
    int ok = 0;
    const char* classes[] = {
        "com/spotify/music/features/artist/TrackRowsPolicy",
        "com/spotify/music/features/artisthub/TrackRowsPolicy",
    };
    const char* methods[] = {"isEnabled", "isTrackRowsEnabled", "canShowTrackRows"};
    for (auto* cn : classes) {
        jclass c = e->FindClass(cn);
        if (!c) { e->ExceptionClear(); continue; }
        for (auto* mn : methods) {
            jmethodID m = e->GetMethodID(c, mn, "()Z");
            if (m && eevee::native_hook::hook(
                         e, c, m, reinterpret_cast<void*>(ret_true), nullptr))
                ++ok;
        }
    }
    status_set("track_rows", ok > 0, ok ? "曲行表示 ON" : "hook 不足");
}
EEVEE_EOF

cat > module/src/main/cpp/hooks/quality.h <<'EEVEE_EOF'
#pragma once
#include <jni.h>
void hooks_quality(JNIEnv* env);
EEVEE_EOF

cat > module/src/main/cpp/hooks/quality.cpp <<'EEVEE_EOF'
#include "quality.h"
#include "../util/jni_util.h"
#include "../util/arthook_compat.h"
#include "../util/status.h"

namespace { jboolean ret_true(JNIEnv*, jobject) { return JNI_TRUE; } }

void hooks_quality(JNIEnv*) {
    JNIEnv* e = attach_thread();
    if (!e) return;
    int ok = 0;
    struct Target { const char* cls; const char* method; const char* sig; };
    const Target pairs[] = {
        {"com/spotify/player/model/AudioQuality", "isVeryHighAvailable", "()Z"},
        {"com/spotify/player/model/AudioQuality", "isHighAvailable",     "()Z"},
        {"com/spotify/player/model/AudioQuality", "isLosslessAvailable", "()Z"},
    };
    for (const auto& p : pairs) {
        jclass c = e->FindClass(p.cls);
        if (!c) { e->ExceptionClear(); continue; }
        jmethodID m = e->GetMethodID(c, p.method, p.sig);
        if (m && eevee::native_hook::hook(
                     e, c, m, reinterpret_cast<void*>(ret_true), nullptr))
            ++ok;
    }
    status_set("quality", ok > 0, ok ? "最高音質を選択可能" : "hook 不足");
}
EEVEE_EOF

cat > module/src/main/cpp/hooks/settings_entry.h <<'EEVEE_EOF'
#pragma once
#include <jni.h>
void hooks_settings_entry(JNIEnv* env);
EEVEE_EOF

cat > module/src/main/cpp/hooks/settings_entry.cpp <<'EEVEE_EOF'
#include "settings_entry.h"
#include "../util/jni_util.h"
#include "../util/log.h"
#include <arthook/Hooked.h>
#include "../util/status.h"

namespace {
arthook::Hooked g_onCreatePreferences;

void onCreatePreferences_hook(JNIEnv* e, jobject thiz, jobject bundle, jstring key) {
    g_onCreatePreferences.invoke<void>(e, thiz, bundle, key);
    if (e->ExceptionCheck()) return;

    jclass cls = e->GetObjectClass(thiz);
    jmethodID getScreen = e->GetMethodID(cls, "getPreferenceScreen",
                                         "()Landroidx/preference/PreferenceScreen;");
    if (!getScreen) { e->ExceptionClear(); return; }
    jobject screen = e->CallObjectMethod(thiz, getScreen);
    if (!screen) return;

    jclass pCls = e->FindClass("androidx/preference/Preference");
    if (!pCls) { e->ExceptionClear(); return; }
    jmethodID pInit = e->GetMethodID(pCls, "<init>", "(Landroid/content/Context;)V");
    jmethodID getCtx = e->GetMethodID(cls, "requireContext", "()Landroid/content/Context;");
    jobject ctx = e->CallObjectMethod(thiz, getCtx);
    jobject pref = e->NewObject(pCls, pInit, ctx);

    jmethodID setTitle = e->GetMethodID(pCls, "setTitle", "(Ljava/lang/CharSequence;)V");
    jmethodID setSum = e->GetMethodID(pCls, "setSummary", "(Ljava/lang/CharSequence;)V");
    jmethodID setKey = e->GetMethodID(pCls, "setKey", "(Ljava/lang/String;)V");
    e->CallVoidMethod(pref, setTitle, e->NewStringUTF("EeveeSpotify for Android"));
    e->CallVoidMethod(pref, setSum, e->NewStringUTF("Premium 偽装 / 広告除去 / 動作状態"));
    e->CallVoidMethod(pref, setKey, e->NewStringUTF("eevee_settings_entry"));

    jclass iCls = e->FindClass("android/content/Intent");
    if (iCls) {
        jmethodID iInit = e->GetMethodID(iCls, "<init>", "()V");
        jobject intent = e->NewObject(iCls, iInit);
        jmethodID setCls = e->GetMethodID(iCls, "setClassName",
            "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;");
        e->CallObjectMethod(intent, setCls,
            e->NewStringUTF("com.eevee.android"),
            e->NewStringUTF("com.eevee.android.ui.SettingsActivity"));
        jmethodID addFlags = e->GetMethodID(iCls, "addFlags", "(I)Landroid/content/Intent;");
        e->CallObjectMethod(intent, addFlags, (jint)0x10000000);
        jmethodID setIntent = e->GetMethodID(pCls, "setIntent", "(Landroid/content/Intent;)V");
        if (setIntent) e->CallVoidMethod(pref, setIntent, intent);
    } else e->ExceptionClear();

    jclass sCls = e->GetObjectClass(screen);
    jmethodID add = e->GetMethodID(sCls, "addPreference",
                                   "(Landroidx/preference/Preference;)Z");
    if (add) e->CallBooleanMethod(screen, add, pref);
    else e->ExceptionClear();

    status_set("settings_entry", true, "設定に項目を注入");
}
}

void hooks_settings_entry(JNIEnv*) {
    JNIEnv* e = attach_thread();
    if (!e) return;
    jclass c = e->FindClass("androidx/preference/PreferenceFragmentCompat");
    if (!c) {
        e->ExceptionClear();
        status_set("settings_entry", false, "PreferenceFragmentCompat 不在");
        return;
    }
    jmethodID m = e->GetMethodID(c, "onCreatePreferences",
                                 "(Landroid/os/Bundle;Ljava/lang/String;)V");
    const arthook::Status result = m
        ? g_onCreatePreferences.install(
              e, c, "onCreatePreferences", "(Landroid/os/Bundle;Ljava/lang/String;)V",
              reinterpret_cast<void*>(onCreatePreferences_hook))
        : arthook::Status::kMethodNotFound;
    if (result == arthook::Status::kOk)
        status_set("settings_entry", true, "設定 hook 登録");
    else {
        elog("ArtHook could not install settings hook: %s",
             arthook::StatusToString(result));
        status_set("settings_entry", false, "hook 失敗");
    }
}
EEVEE_EOF

cat > module/src/main/cpp/module.cpp <<'EEVEE_EOF'
#include <jni.h>
#include <unistd.h>
#include <cstring>
#include <thread>
#include <arthook/ArtHook.h>
#include "zygisk.hpp"
#include "util/jni_util.h"
#include "util/log.h"
#include "util/status.h"
#include "hooks/product_state.h"
#include "hooks/ads.h"
#include "hooks/track_rows.h"
#include "hooks/quality.h"
#include "hooks/settings_entry.h"

static const char* kPkg = "com.spotify.music";
static JavaVM* g_vm = nullptr;

class EeveeModule : public zygisk::ModuleBase {
public:
    void onLoad(zygisk::Api* api, JNIEnv*) override { api_ = api; }

    void preAppSpecialize(zygisk::AppSpecializeArgs* args) override {
        if (!args || !args->nice_name || !g_vm) return;
        JNIEnv* env = nullptr;
        g_vm->GetEnv(reinterpret_cast<void**>(&env), JNI_VERSION_1_6);
        if (!env) return;
        const char* name = env->GetStringUTFChars(args->nice_name, nullptr);
        is_target_ = name && strcmp(name, kPkg) == 0;
        if (name) env->ReleaseStringUTFChars(args->nice_name, name);
        if (is_target_)
            api_->setOption(api_, zygisk::Option::FORCE_DENYLIST_UNMOUNT, true);
    }

    void postAppSpecialize(const zygisk::AppSpecializeArgs*) override {
        if (!is_target_) return;
        jni_util_init(g_vm);
        std::thread([] {
            JNIEnv* e = attach_thread();
            if (!e) return;
            for (int i = 0; i < 50; ++i) {
                jclass c = e->FindClass("com/spotify/music/SpotifyApplication");
                if (c) { e->ExceptionClear(); break; }
                e->ExceptionClear();
                usleep(100 * 1000);
            }
            status_reset();
            const arthook::Status init_status = arthook::Initialize(e);
            if (init_status != arthook::Status::kOk) {
                elog("ArtHook initialization failed: %s",
                     arthook::StatusToString(init_status));
                status_set("hook_engine", false, arthook::StatusToString(init_status));
                status_flush();
                detach_thread();
                return;
            }
            status_set("hook_engine", true, "ArtHook initialized");
            hooks_product_state(e);
            hooks_ads(e);
            hooks_track_rows(e);
            hooks_quality(e);
            hooks_settings_entry(e);
            status_flush();
            elog("hooks installed");
            detach_thread();
        }).detach();
    }

private:
    zygisk::Api* api_ = nullptr;
    bool is_target_ = false;
};

REGISTER_ZYGISK_MODULE(EeveeModule)

extern "C" jint JNI_OnLoad(JavaVM* vm, void*) { g_vm = vm; return JNI_VERSION_1_6; }
EEVEE_EOF

cat > module/src/main/zygisk/module.prop <<'EEVEE_EOF'
id=eeveeandroid
name=EeveeSpotify for Android
version=1.0.0
versionCode=1
author=you
description=Spotify Premium 偽装 / 広告除去 / 設定行注入 (KernelSU + Zygisk Next)
EEVEE_EOF

cat > module/src/main/zygisk/customize.sh <<'EEVEE_EOF'
#!/system/bin/sh
SKIPUNZIP=0
ui_print "- EeveeSpotify for Android"
ui_print "- Zygisk を有効化してください"
set_perm_recursive "$MODPATH" 0 0 0755 0644
EEVEE_EOF

cat > module/src/main/zygisk/post-fs-data.sh <<'EEVEE_EOF'
#!/system/bin/sh
MODDIR=${0%/*}
mkdir -p /storage/emulated/0/Android/data/com.eevee.android/files
chmod 0777 /storage/emulated/0/Android/data/com.eevee.android/files
EEVEE_EOF

cat > module/src/main/zygisk/service.sh <<'EEVEE_EOF'
#!/system/bin/sh
MODDIR=${0%/*}
until [ "$(getprop sys.boot_completed)" = "1" ]; do sleep 1; done
mkdir -p /storage/emulated/0/Android/data/com.eevee.android/files
chmod 0777 /storage/emulated/0/Android/data/com.eevee.android/files
EEVEE_EOF

cat > module/src/main/zygisk/uninstall.sh <<'EEVEE_EOF'
#!/system/bin/sh
rm -f /storage/emulated/0/Android/data/com.eevee.android/files/status.json
EEVEE_EOF

# ---------- scripts ----------
cat > scripts/preflight.sh <<'EEVEE_EOF'
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
fail() { echo "NG: $1" >&2; exit 1; }

[ -f module/src/main/cpp/CMakeLists.txt ] || fail "CMakeLists.txt が無い"
grep -q 'ARTHOOK_DIR' module/src/main/cpp/CMakeLists.txt || fail "CMakeLists.txt に ARTHOOK_DIR が無い"
[ -f third_party/arthook/CMakeLists.txt ] || fail "ArtHook が未取得です"
[ -f third_party/arthook/include/arthook/ArtHook.h ] || fail "ArtHook API header が無い"
[ -f third_party/arthook/LICENSE ] || fail "ArtHook license が無い"
[ -f module/src/main/cpp/util/arthook_compat.h ] || fail "arthook_compat.h が無い"
missing=$(grep -L 'arthook_compat.h' module/src/main/cpp/hooks/{product_state,ads,track_rows,quality}.cpp || true)
[ -z "$missing" ] || fail "hook adapter 未設定: $missing"
grep -q 'arthook::Initialize' module/src/main/cpp/module.cpp || fail "ArtHook が初期化されていません"
grep -q 'arm64-v8a' module/build.gradle.kts || fail "arm64-v8a ABI が無い"
grep -q 'arm64-v8a' .github/workflows/build.yml || fail "workflow の arm64-v8a package が無い"

echo "OK: ArtHook dependency, API, and ABI are configured"
EEVEE_EOF
chmod +x scripts/preflight.sh

# ---------- CI ----------
cat > .github/workflows/build.yml <<'EEVEE_EOF'
name: build
on: [push, workflow_dispatch]
permissions:
  contents: write
jobs:
  build:
    runs-on: ubuntu-latest
    env:
      ANDROID_HOME: /usr/local/lib/android/sdk
      ANDROID_SDK_ROOT: /usr/local/lib/android/sdk
    steps:
      - uses: actions/checkout@v4

      - uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: '17'

      - name: Fetch ArtHook
        run: ./scripts/fetch_arthook.sh

      - name: Preflight
        run: ./scripts/preflight.sh

      - name: Install SDK packages
        run: |
          set -e
          SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
          [ -x "$SDKM" ] || SDKM="$(find "$ANDROID_HOME/cmdline-tools" -name sdkmanager | head -1)"
          yes | "$SDKM" --licenses > /dev/null || true
          "$SDKM" --install "platform-tools" "platforms;android-34" \
            "build-tools;34.0.0" "ndk;26.1.10909125" > /dev/null

      - name: Gradle wrapper
        run: |
          if [ ! -x gradlew ]; then gradle wrapper --gradle-version 8.7; fi
          chmod +x gradlew

      - name: Build APK
        run: ./gradlew :app:assembleRelease --no-daemon

      - name: Package module zip
        run: |
          set -e
          ./gradlew :module:externalNativeBuildRelease --no-daemon
          mkdir -p out/zygisk/arm64-v8a out/LICENSES
          find module/build -name libeeveeandroid.so -path '*arm64-v8a*' -exec cp {} out/zygisk/arm64-v8a/ \;
          cp module/src/main/zygisk/* out/
          cp third_party/arthook/LICENSE out/LICENSES/ArtHook-Apache-2.0.txt
          cd out && zip -r ../EeveeAndroid.zip . && cd ..

      - uses: softprops/action-gh-release@v2
        if: github.ref == 'refs/heads/main'
        with:
          tag_name: v1.0.0-${{ github.run_number }}
          files: |
            app/build/outputs/apk/release/app-release.apk
            EeveeAndroid.zip
EEVEE_EOF

# ---------- ArtHook ----------
cat > scripts/fetch_arthook.sh <<'EEVEE_EOF'
#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

readonly repository="https://github.com/aimardcr/ArtHook.git"
readonly revision="30fd9239e096c0e05d4745a3e13e456486a0e7c2"
readonly destination="third_party/arthook"

mkdir -p third_party
if [ ! -d "$destination/.git" ]; then
  if [ -e "$destination" ]; then
    echo "Refusing to overwrite non-git path: $destination" >&2
    exit 1
  fi
  git init -q "$destination"
  git -C "$destination" remote add origin "$repository"
fi

if [ "$(git -C "$destination" remote get-url origin)" != "$repository" ]; then
  echo "Unexpected ArtHook remote in $destination" >&2
  exit 1
fi

git -C "$destination" fetch -q --depth 1 origin "$revision"
git -C "$destination" checkout -q --detach FETCH_HEAD
test -f "$destination/CMakeLists.txt"
test -f "$destination/include/arthook/ArtHook.h"
test -f "$destination/LICENSE"
echo "ArtHook revision: $(git -C "$destination" rev-parse --short HEAD)"
EEVEE_EOF
chmod +x scripts/fetch_arthook.sh

./scripts/fetch_arthook.sh || \
  echo "ArtHook の取得に失敗。CI でも取得するので生成は続けます"

if command -v gradle > /dev/null 2>&1; then
  gradle wrapper --gradle-version 8.7 > /dev/null
  echo "gradle wrapper を生成"
else
  echo "gradle 無し: CI 側で wrapper を生成します"
fi

echo
echo "生成完了: $(find . -type f -not -path './.git/*' -not -path './third_party/*' | wc -l) ファイル"
echo "次: ./scripts/preflight.sh を実行して OK を確認"