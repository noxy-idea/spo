cmake_minimum_required(VERSION 3.18.1)
project(spo)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(spo SHARED
    module.cpp
    hooks/ads.cpp
    hooks/plan_line.cpp          # ← 追加
    hooks/product_state.cpp
    hooks/quality.cpp
    hooks/settings_entry.cpp
    hooks/track_rows.cpp
    util/jni_util.cpp
    util/log.cpp
    util/status.cpp
)

target_include_directories(spo PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
target_link_libraries(spo log)
