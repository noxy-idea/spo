#include "log.h"
#include <android/log.h>
#include <cstdarg>

void elog(const char* fmt, ...) {
    va_list ap; va_start(ap, fmt);
    __android_log_vprint(ANDROID_LOG_INFO, "EeveeAndroid", fmt, ap);
    va_end(ap);
}
