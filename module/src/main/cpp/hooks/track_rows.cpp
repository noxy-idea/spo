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
