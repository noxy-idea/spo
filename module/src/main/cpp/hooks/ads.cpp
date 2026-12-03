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
