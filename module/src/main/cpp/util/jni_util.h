#pragma once
#include <jni.h>

void jni_util_init(JavaVM* vm);
JNIEnv* attach_thread();
void detach_thread();
