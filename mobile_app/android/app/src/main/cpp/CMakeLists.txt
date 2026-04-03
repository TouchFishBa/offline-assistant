cmake_minimum_required(VERSION 3.10.2)
project("llm_bridge")

# 设置 C++ 标准
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# 只编译 arm64-v8a
if(NOT ${ANDROID_ABI} STREQUAL "arm64-v8a")
    message(STATUS "Skipping build for ${ANDROID_ABI}, only arm64-v8a is supported")
    return()
endif()

# 设置 llama.cpp 头文件路径（本地内嵌，不依赖外部目录）
set(LLAMA_HEADERS_DIR "${CMAKE_CURRENT_SOURCE_DIR}/llama_headers")

# 添加 llama.cpp 的头文件路径
include_directories(
    ${LLAMA_HEADERS_DIR}
)

# 创建共享库
add_library(
    llm_bridge
    SHARED
    llm_bridge.cpp
)

# 链接 llama 库 - 使用完整路径
set(JNI_LIBS_DIR ${CMAKE_SOURCE_DIR}/../jniLibs/${ANDROID_ABI})

add_library(llama SHARED IMPORTED)
set_target_properties(llama PROPERTIES IMPORTED_LOCATION ${JNI_LIBS_DIR}/libllama.so)

add_library(ggml SHARED IMPORTED)
set_target_properties(ggml PROPERTIES IMPORTED_LOCATION ${JNI_LIBS_DIR}/libggml.so)

add_library(ggml-base SHARED IMPORTED)
set_target_properties(ggml-base PROPERTIES IMPORTED_LOCATION ${JNI_LIBS_DIR}/libggml-base.so)

add_library(ggml-cpu SHARED IMPORTED)
set_target_properties(ggml-cpu PROPERTIES IMPORTED_LOCATION ${JNI_LIBS_DIR}/libggml-cpu.so)

find_library(log-lib log)

# 链接库
target_link_libraries(
    llm_bridge
    llama
    ggml
    ggml-base
    ggml-cpu
    ${log-lib}
)
