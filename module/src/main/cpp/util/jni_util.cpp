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
