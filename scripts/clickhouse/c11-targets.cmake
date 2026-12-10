# C11Tester bring-up: narrow gtest binary for the MemoryTracker / ProfileEvents
# components.  Unmodified test sources from src/Common/tests (also part of
# unit_tests_dbms), linked only against clickhouse_common_io instead of all of
# dbms; googletest's own main (gmock_main.cc) instead of gtest_main.cpp, which
# needs a global Context (dbms).  Included at the end of src/CMakeLists.txt.
if (ENABLE_TESTS)
    set (_c11_t "${ClickHouse_SOURCE_DIR}/src/Common/tests")
    clickhouse_add_executable(c11_unit_tests_common
        ${_c11_t}/gtest_memory_tracker_parent.cpp
        ${_c11_t}/gtest_profile_events.cpp
        ${_c11_t}/gtest_per_cpu_memory.cpp)
    target_compile_options(c11_unit_tests_common PRIVATE -Wno-sign-compare
        -UFMT_DISALLOW_POINTERS -U_LIBCPP_DISALLOW_PRINTING_POINTERS)
    target_link_libraries(c11_unit_tests_common PRIVATE
        ch_contrib::gmock_all ch_contrib::gtest clickhouse_common_io)
endif ()

# Second, larger target: the MemoryTracker / OvercommitTracker gtests that need
# dbms (Interpreters/ProcessList.h, TraceCollector.h).  Same libraries as
# unit_tests_dbms, but only these test sources plus the project's gtest main.
if (ENABLE_TESTS)
    clickhouse_add_executable(c11_unit_tests_dbms
        ${_c11_t}/gtest_main.cpp
        ${_c11_t}/gtest_global_context.cpp
        ${_c11_t}/gtest_memory_tracker.cpp
        ${_c11_t}/gtest_overcommit_tracker.cpp)
    target_compile_options(c11_unit_tests_dbms PRIVATE -Wno-sign-compare
        -UFMT_DISALLOW_POINTERS -U_LIBCPP_DISALLOW_PRINTING_POINTERS)
    target_compile_definitions(c11_unit_tests_dbms PRIVATE
        CLICKHOUSE_TESTS_CONFIG_DIR="${ClickHouse_SOURCE_DIR}/tests/config")
    target_link_libraries(c11_unit_tests_dbms PRIVATE
        ch_contrib::gmock_all ch_contrib::gtest clickhouse_functions
        clickhouse_aggregate_functions clickhouse_parsers clickhouse_storages_system
        clickhouse_wyrd dbms clickhouse_common_zookeeper_base clickhouse_common_config
        clickhouse_common_zookeeper readpassphrase ch_contrib::lz4)
endif ()
