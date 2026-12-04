#include "status.h"
#include <cstdio>
#include <mutex>
#include <string>
#include <vector>

namespace {
struct Item { std::string id, detail; bool ok; };
std::mutex g_lock;
std::vector<Item> g_items;
const char* kPath =
    "/storage/emulated/0/Android/data/com.eevee.android/files/status.json";
}

void status_reset() { std::lock_guard l(g_lock); g_items.clear(); }

void status_set(const char* id, bool ok, const char* detail) {
    std::lock_guard l(g_lock);
    for (auto& i : g_items)
        if (i.id == id) { i.ok = ok; i.detail = detail; return; }
    g_items.push_back({id, detail, ok});
}

std::string status_line() {
    std::lock_guard l(g_lock);
    std::string s = "spo — 有効: ";
    bool first = true;
    for (auto& i : g_items) {
        if (!i.ok || i.id == "settings_entry") continue;
        if (!first) s += ", ";
        s += i.id;
        first = false;
    }
    if (first) s += "なし";
    return s;
}

void status_flush() {
    std::lock_guard l(g_lock);
    FILE* f = fopen(kPath, "w");
    if (!f) return;
    fputs("{\"active\":true,\"items\":[", f);
    for (size_t n = 0; n < g_items.size(); ++n) {
        if (n) fputc(',', f);
        fprintf(f, "{\"id\":\"%s\",\"ok\":%s,\"detail\":\"%s\"}",
                g_items[n].id.c_str(), g_items[n].ok ? "true" : "false",
                g_items[n].detail.c_str());
    }
    fputs("]}", f);
    fclose(f);
}
