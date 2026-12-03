#pragma once
#include <pine.h>

namespace pine {
inline bool hook(jmethodID method, void* replace, void** backup) {
    return Hook(art::ArtMethod::FromReflectedMethod(method), replace, backup);
}
}
