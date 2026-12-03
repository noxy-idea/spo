cmake_minimum_required(VERSION 3.22.1)
project(eeveeandroid CXX)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

get_filename_component(ARTHOOK_DIR
    "${CMAKE_CURRENT_SOURCE_DIR}/../../../../third_party/arthook" ABSOLUTE)
if(NOT EXISTS "${ARTHOOK_DIR}/include/arthook/ArtHook.h")
    message(FATAL_ERROR "ArtHook が見つかりません: ${ARTHOOK_DIR}")
endif()

add_subdirectory("${ARTHOOK_DIR}" "${CMAKE_BINARY_DIR}/arthook")

add_library(eeveeandroid SHARED
    module.cpp
    util/log.cpp
    util/jni_util.cpp
    util/status.cpp
    hooks/product_state.cpp
    hooks/ads.cpp
    hooks/track_rows.cpp
    hooks/quality.cpp
    hooks/settings_entry.cpp)

target_include_directories(eeveeandroid PRIVATE
    "${CMAKE_CURRENT_SOURCE_DIR}")

target_link_libraries(eeveeandroid PRIVATE arthook::arthook log android)
target_compile_options(eeveeandroid PRIVATE -fvisibility=hidden -fno-exceptions -fno-rtti -O2)
