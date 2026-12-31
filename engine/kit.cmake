# The phones' engine as one CMake target. docs/building.md says how a program uses it.
#   yremote_kit_deps(<dir>)      libuv, yyjson, ybase, Monocypher and libnpf from <dir>, for a program that has none of them.
#                                A program that has them (it uses libnpf itself) does not call this: its own targets of
#                                these names are used, and there is one of each in the app
#   yremote_kit(<target> IDENT <file.c> [LIB <dir>] [ZSTD <target>])
#     <target>   a static library: libyremote's viewer and what it needs
#     IDENT      a C file of the program's that defines `const yr_ident yremote_ident` (yremote/base/ident.h), and ybase's
#                YB_APP (base/app.h) unless the program's own libraries do
#     LIB        libyremote; the folder beside yremote-kit when not given
#     ZSTD       the program's own zstd, when it has one
set(YREMOTE_KIT_ENGINE ${CMAKE_CURRENT_LIST_DIR})
get_filename_component(YREMOTE_KIT_BESIDE ${CMAKE_CURRENT_LIST_DIR}/../.. ABSOLUTE)

if(NOT CMAKE_SYSTEM_NAME MATCHES "^(Android|iOS)$")
    message(FATAL_ERROR "yremote-kit is for a phone: tools/build-engine.sh")
endif()

macro(yremote_kit_lib_dir)
    if(NOT YREMOTE_KIT_LIB)
        set(YREMOTE_KIT_LIB ${YREMOTE_KIT_BESIDE}/libyremote)
    endif()
    if(NOT EXISTS "${YREMOTE_KIT_LIB}/cmake/deps.cmake")
        message(FATAL_ERROR "no libyremote in ${YREMOTE_KIT_LIB} (LIB, or -DYREMOTE_KIT_LIB=)")
    endif()
endmacro()

macro(yremote_kit_deps DIR)
    yremote_kit_lib_dir()
    include(${YREMOTE_KIT_LIB}/cmake/deps.cmake)
    yremote_add_deps(${DIR} OFF)
endmacro()

function(yremote_kit TARGET)
    cmake_parse_arguments(K "" "IDENT;LIB;ZSTD" "" ${ARGN})
    if(NOT K_IDENT)
        message(FATAL_ERROR "yremote_kit: IDENT, the program's identity (yremote/base/ident.h)")
    endif()
    if(K_LIB)
        set(YREMOTE_KIT_LIB ${K_LIB})
    endif()
    yremote_kit_lib_dir()
    foreach(t uv_a yyjson ybase yos_files monocypher npf_common)
        if(NOT TARGET ${t})
            message(FATAL_ERROR "yremote_kit: no target ${t}: yremote_kit_deps(), or an ALIAS of the program's own")
        endif()
    endforeach()
    if(K_ZSTD)
        set(YREMOTE_ZSTD_TARGET ${K_ZSTD} CACHE STRING "" FORCE)
    endif()
    set(YREMOTE_LIB_UI OFF CACHE BOOL "" FORCE)
    set(YREMOTE_LIB_TESTS OFF CACHE BOOL "" FORCE)
    add_subdirectory(${YREMOTE_KIT_LIB} yremote-kit-engine)
    get_filename_component(ident ${K_IDENT} ABSOLUTE)
    add_library(${TARGET} STATIC ${ident} ${YREMOTE_KIT_ENGINE}/kit.c)
    set_target_properties(${TARGET} PROPERTIES C_STANDARD 99 C_STANDARD_REQUIRED ON)
    target_include_directories(${TARGET} PUBLIC ${YREMOTE_KIT_ENGINE})
    target_compile_options(${TARGET} PRIVATE -Wall -Wextra -Wshadow -Wno-unused-parameter)
    target_link_libraries(${TARGET} PUBLIC yremote_core)
endfunction()
