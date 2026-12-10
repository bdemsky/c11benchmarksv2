# CMAKE_PROJECT_INCLUDE for the C11Tester bring-up build: conan normally
# provides the target openssl::openssl; map it to the system OpenSSL.
find_package(OpenSSL REQUIRED)
if (NOT TARGET openssl::openssl)
  add_library(openssl::openssl INTERFACE IMPORTED GLOBAL)
  target_link_libraries(openssl::openssl INTERFACE OpenSSL::SSL OpenSSL::Crypto)
endif()
