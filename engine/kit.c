#include "kit.h"

#include "yremote/base/ident.h"

extern const yr_ident yremote_ident;     /* the program's (kit.cmake, IDENT) */

void yremote_kit_start(void) { yr_ident_set(&yremote_ident); }
