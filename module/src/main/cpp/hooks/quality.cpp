#include "quality.h"
#include "../util/jni_util.h"
#include "../util/arthook_compat.h"
#include "../util/status.h"

namespace { jboolean ret_true(JNIEnv*, jobject) { return JNI_TRUE; } }

void hooks_quality(JNIEnv*) {
    JNIEnv* e = attach_thread();
    if (!e) return;
    int ok = 0;
    const char* pairs[][2] = {
        {"com/spotify/player/model/AudioQuality", "isVeryHighAvailable", "()Z"},
        {"com/spotify/player/model/AudioQuality", "isHighAvailable",     "()Z"},
        {"com/spotify/player/model/AudioQuality", "isLosslessAvailable", "()Z"},
    };
    for (auto& p : pairs) {
        jclass c = e->FindClass(p[0]);
        if (!c) { e->ExceptionClear(); continue; }
        jmethodID m = e->GetMethodID(c, p[1], p[2]);
        if (m && eevee::native_hook::hook(
                     e, c, m, reinterpret_cast<void*>(ret_true), nullptr))
            ++ok;
    }
    status_set("quality", ok > 0, ok ? "最高音質を選択可能" : "hook 不足");
}
