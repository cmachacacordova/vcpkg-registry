include("$ENV{VCPKG_HOME}/scripts/toolchains/linux.cmake")

set(CMAKE_C_COMPILER "/usr/bin/clang" CACHE FILEPATH "C compiler")
set(CMAKE_CXX_COMPILER "/usr/bin/clang++" CACHE FILEPATH "C++ compiler")

string(APPEND CMAKE_C_FLAGS_INIT " -fvisibility=default ")
string(APPEND CMAKE_CXX_FLAGS_INIT " -fvisibility=default -fno-visibility-inlines-hidden ")

set(CMAKE_AR "/usr/bin/llvm-ar")
set(CMAKE_NM "/usr/bin/llvm-nm")
set(CMAKE_RANLIB "/usr/bin/llvm-ranlib")

foreach(lang IN ITEMS C CXX)
    set(CMAKE_${lang}_COMPILER_AR "${CMAKE_AR}")
    set(CMAKE_${lang}_COMPILER_RANLIB "${CMAKE_RANLIB}")
endforeach()

set(CMAKE_POSITION_INDEPENDENT_CODE ON)
set(CMAKE_INTERPROCEDURAL_OPTIMIZATION_RELEASE ON)
set(CMAKE_LINKER_TYPE LLD)
