#pragma once
void status_reset();
void status_set(const char* id, bool ok, const char* detail);
void status_flush();
std::string status_line();   // 例: "spo — 有効: premium, ads"
