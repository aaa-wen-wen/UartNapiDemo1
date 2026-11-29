# entry/src/main/cpp/CMakeLists.txt
cmake_minimum_required(VERSION 3.16)

# 设置源码文件
set(NATIVE_SOURCES
    uart_napi.cpp
)

add_definitions("-DLOG_DOMAIN=0x0000")
add_definitions("-DLOG_TAG=\"testTag\"")
# 创建共享库
add_library(entry SHARED ${NATIVE_SOURCES})

# 包含目录
target_include_directories(entry PRIVATE .)

# 链接必要的NAPI库
target_link_libraries(entry PUBLIC libace_napi.z.so libhilog_ndk.z.so libuv.so)