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
