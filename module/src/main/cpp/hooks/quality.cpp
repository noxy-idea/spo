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
