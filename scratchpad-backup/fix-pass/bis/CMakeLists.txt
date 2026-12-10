# Out-of-tree build of the C11Tester instrumentation pass as an LLVM
# new-pass-manager plugin:
#   cmake -S . -B build -DLLVM_DIR=/usr/lib/llvm-21/lib/cmake/llvm
#   cmake --build build
#   clang -fpass-plugin=build/libCDSPass.so ...
cmake_minimum_required(VERSION 3.20)
project(CDSPass CXX)

find_package(LLVM REQUIRED CONFIG)
message(STATUS "Using LLVM ${LLVM_PACKAGE_VERSION} from ${LLVM_DIR}")

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

add_library(CDSPass MODULE CDSPass.cpp)
target_include_directories(CDSPass SYSTEM PRIVATE ${LLVM_INCLUDE_DIRS})
separate_arguments(LLVM_DEFS NATIVE_COMMAND "${LLVM_DEFINITIONS}")
target_compile_definitions(CDSPass PRIVATE ${LLVM_DEFS})

# LLVM is (typically) built with no C++ RTTI. We need to match that.
if(NOT LLVM_ENABLE_RTTI)
  target_compile_options(CDSPass PRIVATE -fno-rtti)
endif()

if(APPLE)
  set_target_properties(CDSPass PROPERTIES LINK_FLAGS "-undefined dynamic_lookup")
endif()
