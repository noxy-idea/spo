#pragma once
#include <jni.h>
#include <sys/types.h>
#include <cstdint>
#include <cstddef>

#define ZYGISK_API_VERSION 4

namespace zygisk {

struct Api;
struct AppSpecializeArgs;
struct ServerSpecializeArgs;

class ModuleBase {
public:
    virtual void onLoad(Api*, JNIEnv*) {}
    virtual void preAppSpecialize(AppSpecializeArgs*) {}
    virtual void postAppSpecialize(const AppSpecializeArgs*) {}
    virtual void preServerSpecialize(ServerSpecializeArgs*) {}
    virtual void postServerSpecialize(const ServerSpecializeArgs*) {}
    virtual ~ModuleBase() = default;
};

struct AppSpecializeArgs {
    jint &uid; jint &gid; jintArray &gids; jint &runtime_flags;
    jobjectArray &rlimits; jint &mount_external; jstring &se_info;
    jstring &nice_name; jstring &instruction_set; jstring &app_data_dir;

    jintArray *const fds_to_ignore = nullptr;
    jboolean *const is_child_zygote = nullptr;
    jboolean *const is_top_app = nullptr;
    jobjectArray *const pkg_data_info_list = nullptr;
    jobjectArray *const whitelisted_data_info_list = nullptr;
    jboolean *const mount_data_dirs = nullptr;
    jboolean *const mount_storage_dirs = nullptr;

    AppSpecializeArgs() = delete;
};

struct ServerSpecializeArgs {
    jint &uid; jint &gid; jintArray &gids; jint &runtime_flags;
    jobjectArray &rlimits; jint &mount_external; jstring &se_info;
    jstring &nice_name;
    jboolean *const is_system_server = nullptr;
    jboolean *const is_child_zygote = nullptr;
    jintArray *const fds_to_ignore = nullptr;
    jboolean *const mount_data_dirs = nullptr;
    jboolean *const mount_storage_dirs = nullptr;

    ServerSpecializeArgs() = delete;
};

enum class Option : int {
    FORCE_DENYLIST_UNMOUNT = 0,
    DLCLOSE_MODULE_LIBRARY = 1,
};

struct Api {
    int version;
    void (*registerModule)(Api*, ModuleBase*);
    void (*getModuleDir)(Api*, char*, size_t);
    uint32_t (*getFlags)(Api*);
    void (*setOption)(Api*, Option, bool);
    void (*hookJniNativeMethods)(Api*, const char*, JNINativeMethod*, int);
    void (*pltHookRegister)(Api*, const char*, const char*, void*, void**);
    void (*pltHookExclude)(Api*, const char*, const char*, void*);
    void (*pltHookCommit)(Api*);
    bool (*exemptFd)(Api*, int);
};

} // namespace zygisk

#define REGISTER_ZYGISK_MODULE(CLASS)                        \
    __attribute__((visibility("default")))                   \
    void zygisk_module_entry(zygisk::Api *api, JNIEnv *env) { \
        static CLASS module;                                 \
        module.onLoad(api, env);                             \
        api->registerModule(api, &module);                   \
    }
