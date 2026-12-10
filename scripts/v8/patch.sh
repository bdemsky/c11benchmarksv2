#!/bin/bash
# Idempotent changes to the V8 checkout (diff: patch.diff):
#  1. test/unittests/BUILD.gn: extra executable v8_unittests_c11 = the existing gtest files for the
#     components owning the top atomic files, plus the unittest support code (no test edits).
#  2. test/unittests/test-utils.h: platform worker pool 0 (= #cpus-1, max 16) -> 2 threads
#     (thread-count reduction, protocol (a)).
set -e
V=/home/bdemsky/mc/benchmarks/src/v8/v8
cd $V
grep -q v8_unittests_c11 test/unittests/BUILD.gn || cat >> test/unittests/BUILD.gn <<'X'

# C11Tester bring-up (benchmarks/scripts/v8/patch.sh): only the tests for the components that
# own the top atomic files (tagged-field-inl.h, js-dispatch-table-inl.h, wasm-code-manager.h).
v8_executable("v8_unittests_c11") {
  testonly = true
  sources = [
    "compiler/concurrent-shared-function-info-unittest.cc",
    "heap/heap-utils.cc",
    "heap/heap-utils.h",
    "objects/concurrent-descriptor-array-unittest.cc",
    "objects/concurrent-feedback-vector-unittest.cc",
    "objects/concurrent-js-array-unittest.cc",
    "objects/concurrent-module-namespace-unittest.cc",
    "objects/concurrent-prototype-unittest.cc",
    "objects/concurrent-script-context-table-unittest.cc",
    "objects/concurrent-string-unittest.cc",
    "objects/concurrent-transition-array-unittest.cc",
    "run-all-unittests.cc",
    "test-utils.cc",
    "test-utils.h",
    "wasm/wasm-shared-engine-unittest.cc",
  ]
  configs = [
    "../..:cppgc_base_config",
    "../..:external_config",
    "../..:internal_config_base",
    "../..:v8_tracing_config",
    ":gcc_warnings_not_errors",
  ]
  deps = [
    "..:common_test_headers",
    "../..:v8_for_testing",
    "../..:v8_libbase",
    "../..:v8_libplatform",
    "../..:v8_shared_internal_headers",
    "../..:v8_version",
    "../..:wasm_test_common",
    "//testing/gmock",
    "//testing/gtest",
  ]
}
X
sed -i 's/    platform_ = v8::platform::NewDefaultPlatform(\n        0, /XX/' test/unittests/test-utils.h
python3 - <<'X'
p='/home/bdemsky/mc/benchmarks/src/v8/v8/test/unittests/test-utils.h'
s=open(p).read()
s=s.replace("""    platform_ = v8::platform::NewDefaultPlatform(
        0, v8::platform::IdleTaskSupport::kEnabled);""","""    platform_ = v8::platform::NewDefaultPlatform(
        2, v8::platform::IdleTaskSupport::kEnabled);""")
open(p,'w').write(s)
X
git diff > /home/bdemsky/mc/benchmarks/scripts/v8/patch.diff
