# The engine by itself, for a program with no C library of its own that shares anything with it. tools/build-engine.sh
# configures this once for each system unless it is given another folder (--source).
#   -DYREMOTE_KIT_IDENT=<file.c>   the program's identity (kit.cmake, IDENT)
#   -DYREMOTE_KIT_LIB=<dir>        libyremote; -DYREMOTE_KIT_DEPS=<dir>: the libraries it needs. Both: beside yremote-kit
cmake_minimum_required(VERSION 3.20)
if(CMAKE_SYSTEM_NAME STREQUAL "iOS")   # (APPLE is not known before project(); cross-compiling for Android it says the Mac)
    project(yremote_kit C OBJC)
else()
    project(yremote_kit C)
endif()
include(kit.cmake)
if(NOT YREMOTE_KIT_DEPS)
    set(YREMOTE_KIT_DEPS ${YREMOTE_KIT_BESIDE})
endif()
yremote_kit_deps(${YREMOTE_KIT_DEPS})
yremote_kit(yremote_kit IDENT ${YREMOTE_KIT_IDENT})
