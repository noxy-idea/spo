#include "plan_line.h"
#include "../util/jni_util.h"
#include "../util/pine_compat.h"
#include "../util/status.h"

#include <mutex>
#include <string>
#include <unordered_set>

namespace {
jstring (*orig_getText)(JNIEnv*, jobject, jint) = nullptr;
jstring (*orig_getString)(JNIEnv*, jobject, jint) = nullptr;

std::mutex g_cache_lock;
std::unordered_set<jint> g_yes, g_no;

bool resolve_is_plan(JNIEnv* e, jobject res, jint id) {
    {
        std::lock_guard l(g_cache_lock);
        if (g_yes.count(id)) return true;
        if (g_no.count(id)) return false;
    }
    bool hit = false;
    jclass c = e->GetObjectClass(res);
    jmethodID m = c ? e->GetMethodID(c, "getResourceName", "(I)Ljava/lang/String;") : nullptr;
    if (m) {
        auto name = (jstring)e->CallObjectMethod(res, m, id);
        if (e->ExceptionCheck()) { e->ExceptionClear(); name = nullptr; }
        if (name) {
            const char* n = e->GetStringUTFChars(name, nullptr);
            std::string s = n ? n : "";
            if (n) e->ReleaseStringUTFChars(name, n);
            e->DeleteLocalRef(name);
            hit = s.find("plan") != std::string::npos;
        }
    }
    {
        std::lock_guard l(g_cache_lock);
        (hit ? g_yes : g_no).insert(id);
    }
    return hit;
}

jstring getText_hook(JNIEnv* e, jobject res, jint id) {
    if (resolve_is_plan(e, res, id)) return e->NewStringUTF(status_line().c_str());
    return orig_getText ? orig_getText(e, res, id) : nullptr;
}

jstring getString_hook(JNIEnv* e, jobject res, jint id) {
    if (resolve_is_plan(e, res, id)) return e->NewStringUTF(status_line().c_str());
    return orig_getString ? orig_getString(e, res, id) : nullptr;
}
}

void hooks_plan_line(JNIEnv* env) {
    JNIEnv* e = env ? env : attach_thread();
    if (!e) return;
    jclass c = e->FindClass("android/content/res/Resources");
    if (!c) { e->ExceptionClear(); status_set("plan_line", false, "Resources 不在"); return; }
    jmethodID gt = e->GetMethodID(c, "getText", "(I)Ljava/lang/CharSequence;");
    jmethodID gs = e->GetMethodID(c, "getString", "(I)Ljava/lang/String;");
    bool ok = false;
    if (gt) ok = pine::hook(gt, (void*)getText_hook, (void**)&orig_getText) || ok;
    if (gs) ok = pine::hook(gs, (void*)getString_hook, (void**)&orig_getString) || ok;
    status_set("plan_line", ok, ok ? "プラン行を差し替え" : "hook 失敗");
}
