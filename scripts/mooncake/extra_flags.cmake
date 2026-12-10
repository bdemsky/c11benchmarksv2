# Injected with -DCMAKE_PROJECT_INCLUDE (runs right after project()).
# Directory compile options come after CMAKE_CXX_FLAGS on the command line, so
# this overrides common.cmake's -Werror=thread-safety: clang-21 rejects the
# lock annotations in mooncake-store/src/local_ssd/manager.cpp.
add_compile_options($<$<COMPILE_LANGUAGE:CXX>:-Wno-error=thread-safety>)
