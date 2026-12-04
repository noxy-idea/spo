#include "settings_entry.h"
#include "../util/jni_util.h"
#include "../util/pine_compat.h"
#include "../util/status.h"

namespace {
void (*orig_onCreatePreferences)(JNIEnv*, jobject, jobject, jstring) = nullptr;

void onCreatePreferences_hook(JNIEnv* e, jobject thiz, jobject bundle, jstring key) {
    if (orig_onCreatePreferences) orig_onCreatePreferences(e, thiz, bundle, key);

    jclass cls = e->GetObjectClass(thiz);
    jmethodID getScreen = e->GetMethodID(cls, "getPreferenceScreen",
                                         "()Landroidx/preference/PreferenceScreen;");
    if (!getScreen) { e->ExceptionClear(); status_set("settings_entry", false, "getPreferenceScreen 不在"); return; }
    jobject screen = e->CallObjectMethod(thiz, getScreen);
    if (!screen) { status_set("settings_entry", false, "PreferenceScreen 不在"); return; }

    jclass pCls = e->FindClass("androidx/preference/Preference");
    if (!pCls) { e->ExceptionClear(); status_set("settings_entry", false, "Preference 不在"); return; }
    jmethodID pInit = e->GetMethodID(pCls, "<init>", "(Landroid/content/Context;)V");
    jmethodID getCtx = e->GetMethodID(cls, "requireContext", "()Landroid/content/Context;");
    jobject ctx = e->CallObjectMethod(thiz, getCtx);
    jobject pref = e->NewObject(pCls, pInit, ctx);

    jmethodID setTitle = e->GetMethodID(pCls, "setTitle", "(Ljava/lang/CharSequence;)V");
    jmethodID setSum = e->GetMethodID(pCls, "setSummary", "(Ljava/lang/CharSequence;)V");
    jmethodID setKey = e->GetMethodID(pCls, "setKey", "(Ljava/lang/String;)V");
    e->CallVoidMethod(pref, setTitle, e->NewStringUTF("EeveeSpotify for Android"));
    e->CallVoidMethod(pref, setSum, e->NewStringUTF("Premium 偽装 / 広告除去 / 動作状態"));
    e->CallVoidMethod(pref, setKey, e->NewStringUTF("eevee_settings_entry"));

    jclass iCls = e->FindClass("android/content/Intent");
    if (iCls) {
        jmethodID iInit = e->GetMethodID(iCls, "<init>", "()V");
        jobject intent = e->NewObject(iCls, iInit);
        jmethodID setCls = e->GetMethodID(iCls, "setClassName",
            "(Ljava/lang/String;Ljava/lang/String;)Landroid/content/Intent;");
        e->CallObjectMethod(intent, setCls,
            e->NewStringUTF("com.eevee.android"),
            e->NewStringUTF("com.eevee.android.ui.SettingsActivity"));
        jmethodID addFlags = e->GetMethodID(iCls, "addFlags", "(I)Landroid/content/Intent;");
        e->CallObjectMethod(intent, addFlags, (jint)0x10000000);
        jmethodID setIntent = e->GetMethodID(pCls, "setIntent", "(Landroid/content/Intent;)V");
        if (setIntent) e->CallVoidMethod(pref, setIntent, intent);
    } else e->ExceptionClear();

    jclass sCls = e->GetObjectClass(screen);
    jmethodID add = e->GetMethodID(sCls, "addPreference",
                                   "(Landroidx/preference/Preference;)Z");
    if (!add) {
        e->ExceptionClear();
        status_set("settings_entry", false, "addPreference 不在");
        return;
    }
    bool added = e->CallBooleanMethod(screen, add, pref);
    if (e->ExceptionCheck()) { e->ExceptionClear(); added = false; }
    status_set("settings_entry", added, added ? "設定に項目を注入" : "addPreference 失敗");
}
}

void hooks_settings_entry(JNIEnv*) {
    JNIEnv* e = attach_thread();
    if (!e) return;
    jclass c = e->FindClass("androidx/preference/PreferenceFragmentCompat");
    if (!c) {
        e->ExceptionClear();
        status_set("settings_entry", false, "PreferenceFragmentCompat 不在");
        return;
    }
    jmethodID m = e->GetMethodID(c, "onCreatePreferences",
                                 "(Landroid/os/Bundle;Ljava/lang/String;)V");
    if (m && pine::hook(m, (void*)onCreatePreferences_hook,
                        (void**)&orig_onCreatePreferences))
        status_set("settings_entry", false, "hook 登録 (未注入)");
    else
        status_set("settings_entry", false, "hook 失敗");
}
