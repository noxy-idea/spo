#pragma once

#include <string>

// フック適用状況の記録。すべて Spotify プロセス内で完結する。
void status_reset();
void status_set(const char* id, bool ok, const char* detail);

// 表示用の1行サマリ（成功した項目のみ）。
std::string status_line();

// status_line() の内容をファイルへ書き出す（アプリ側の詳細表示用）。
void status_flush();
