# C11Tester bring-up: unit-test / benchmark executables for the components of
# the top atomic files that the open-source CMake tree does not export.
# Same link pattern as the generated util/thread/ut target (util-thread-ut);
# sources are the project's own *_ut.cpp / benchmark files (sizes reduced by
# scripts/catboost/reduce_sizes.sh).  Included at the end of
# CMakeLists.linux-x86_64.txt by scripts/catboost/build.sh.
set(_c11_libs contrib-libs-linux-headers contrib-libs-cxxsupp yutil build-cow-off
    library-cpp-cpuid_check)

# library/cpp/threading/future (future-inl.h): ya.make UNITTEST_FOR(future)
add_executable(c11-future-ut)
target_link_libraries(c11-future-ut PUBLIC ${_c11_libs} cpp-testing-unittest_main cpp-threading-future)
target_allocator(c11-future-ut system_allocator)
target_link_options(c11-future-ut PRIVATE -ldl -lrt -Wl,--no-as-needed -fPIC)
target_sources(c11-future-ut PRIVATE
  ${PROJECT_SOURCE_DIR}/library/cpp/threading/future/future_mt_ut.cpp
  ${PROJECT_SOURCE_DIR}/library/cpp/threading/future/future_ut.cpp
  ${PROJECT_SOURCE_DIR}/library/cpp/threading/future/async_ut.cpp)

# library/cpp/threading/chunk_queue (queue.h): unit test (single-threaded)
add_executable(c11-chunk_queue-ut)
target_link_libraries(c11-chunk_queue-ut PUBLIC ${_c11_libs} cpp-testing-unittest_main cpp-threading-chunk_queue)
target_allocator(c11-chunk_queue-ut system_allocator)
target_link_options(c11-chunk_queue-ut PRIVATE -ldl -lrt -Wl,--no-as-needed -fPIC)
target_sources(c11-chunk_queue-ut PRIVATE
  ${PROJECT_SOURCE_DIR}/library/cpp/threading/chunk_queue/queue_ut.cpp)

# library/cpp/threading/chunk_queue/benchmark: multi-threaded MPMC benchmark
add_executable(c11-chunk_queue-bench)
target_link_libraries(c11-chunk_queue-bench PUBLIC ${_c11_libs} cpp-testing-gbenchmark cpp-threading-chunk_queue)
target_allocator(c11-chunk_queue-bench system_allocator)
target_link_options(c11-chunk_queue-bench PRIVATE -ldl -lrt -Wl,--no-as-needed -fPIC)
target_sources(c11-chunk_queue-bench PRIVATE
  ${PROJECT_SOURCE_DIR}/library/cpp/threading/chunk_queue/benchmark/queue_benchmark.cpp)

# build info symbols (GetArcadiaSourcePath, ...) used by library/cpp/testing/common
vcs_info(c11-future-ut)
vcs_info(c11-chunk_queue-ut)
vcs_info(c11-chunk_queue-bench)
