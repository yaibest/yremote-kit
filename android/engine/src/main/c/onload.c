/* The library's start, for an app with no JNI_OnLoad of its own (jni.cmake, ONLOAD). */
#include "yremote_jni.h"

JNIEXPORT jint JNICALL JNI_OnLoad(JavaVM *vm, void *reserved) { (void)reserved; return yremote_jni_load(vm); }
