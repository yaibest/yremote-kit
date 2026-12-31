/* The bridge for the app's own C beside it, in the one library of the app's (jni.cmake). An app that opens its sessions by
 * grants only (Engine.open) needs none of this but yremote_jni_load, and not that either with ONLOAD. */
#ifndef YREMOTE_JNI_H
#define YREMOTE_JNI_H

#include <jni.h>
#include <stddef.h>

#include "yremote/viewer/phone.h"

/* what the app's JNI_OnLoad calls: finds Engine, sets the program's identity, gives the engine its HTTP. JNI_VERSION_1_6,
 * or -1: the app's JNI_OnLoad gives that back */
jint yremote_jni_load(JavaVM *vm);
/* Engine.news(key), from any thread: for something of the app's that is heard as a session is (Engine.ears; keys below 1) */
void yremote_jni_news(jlong key);

/* a session opened another way than by a grant (YRemote: by its book of computers): c with the app's fields, the hooks are
 * filled in here; open is called once with u. The handle Engine's functions take, or 0 and why[0] */
typedef yr_phone *(*yremote_jni_opener)(yr_phone_cfg *c, void *u, char *err, size_t errcap);
jlong yremote_jni_open(JNIEnv *e, yr_phone_cfg *c, jlong key, yremote_jni_opener open, void *u, jobjectArray why);

#endif
