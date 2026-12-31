/* yremote-kit's one call of its own into the engine: the program's identity (engine/kit.cmake, IDENT) set. Once, before
 * anything else of the engine; RemoteEngine.start (Swift) and yremote_jni_load (Android) do it. More than once is no harm. */
#ifndef YREMOTE_KIT_H
#define YREMOTE_KIT_H

#define YREMOTE_KIT_VERSION_MAJOR 0
#define YREMOTE_KIT_VERSION_MINOR 1
#define YREMOTE_KIT_VERSION_PATCH 2

void yremote_kit_start(void);

#endif
