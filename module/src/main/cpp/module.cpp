#include <jni.h>
#include <unistd.h>
#include <cstring>
#include <thread>
#include <arthook/ArtHook.h>
#include "zygisk.hpp"
#include "util/jni_util.h"
#include "util/log.h"
#include "util/status.h"
#include "hooks/product_state.h"
#include "hooks/ads.h"
#include "hooks/track_rows.h"
#include "hooks/quality.h"
#include "hooks/settings_entry.h"

static const char* kPkg = "com.spotify.music";
static JavaVM* g_vm = nullptr;

class EeveeModule : public zygisk::ModuleBase {
public:
    void onLoad(zygisk::Api* api, JNIEnv*) override { api_ = api; }

    void preAppSpecialize(zygisk::AppSpecializeArgs* args) override {
        if (!args || !args->nice_name || !g_vm) return;
        JNIEnv* env = nullptr;
        g_vm->GetEnv(reinterpret_cast<void**>(&env), JNI_VERSION_1_6);
        if (!env) return;
        const char* name = env->GetStringUTFChars(args->nice_name, nullptr);
        is_target_ = name && strcmp(name, kPkg) == 0;
        if (name) env->ReleaseStringUTFChars(args->nice_name, name);
        if (is_target_)
            api_->setOption(api_, zygisk::Option::FORCE_DENYLIST_UNMOUNT, true);
    }

    void postAppSpecialize(const zygisk::AppSpecializeArgs*) override {
        if (!is_target_) return;
        jni_util_init(g_vm);
        std::thread([] {
            JNIEnv* e = attach_thread();
            if (!e) return;
            for (int i = 0; i < 50; ++i) {
                jclass c = e->FindClass("com/spotify/music/SpotifyApplication");
                if (c) { e->ExceptionClear(); break; }
                e->ExceptionClear();
                usleep(100 * 1000);
            }
            status_reset();
            const arthook::Status init_status = arthook::Initialize(e);
            if (init_status != arthook::Status::kOk) {
                elog("ArtHook initialization failed: %s",
                     arthook::StatusToString(init_status));
                status_set("hook_engine", false, arthook::StatusToString(init_status));
                status_flush();
                detach_thread();
                return;
            }
            status_set("hook_engine", true, "ArtHook initialized");
            hooks_product_state(e);
            hooks_ads(e);
            hooks_track_rows(e);
            hooks_quality(e);
            hooks_settings_entry(e);
            status_flush();
            elog("hooks installed");
            detach_thread();
        }).detach();
    }

private:
    zygisk::Api* api_ = nullptr;
    bool is_target_ = false;
};

REGISTER_ZYGISK_MODULE(EeveeModule)

extern "C" jint JNI_OnLoad(JavaVM* vm, void*) { g_vm = vm; return JNI_VERSION_1_6; }
