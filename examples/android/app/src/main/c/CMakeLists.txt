# The app's one library: the kit's bridge over the engine, nothing of its own.
cmake_minimum_required(VERSION 3.22)
project(kitviewer C)
include(${CMAKE_CURRENT_SOURCE_DIR}/../../../../../../android/jni.cmake)
add_library(kitviewer SHARED)
yremote_kit_jni(kitviewer ENGINE ${ENGINE} ONLOAD)
