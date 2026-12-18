if(NOT EXISTS "${CURRENT_INSTALLED_DIR}/include/zlib.h")
    message(FATAL_ERROR "Set ZLIB_COMPAT to ON for zlib-ng in your triplet.")
endif()

set(VCPKG_POLICY_EMPTY_PACKAGE enabled)
