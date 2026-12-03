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
