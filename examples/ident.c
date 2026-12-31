/* The examples' identity for the engine (engine/kit.cmake, IDENT): a program of its own has its own names here. */
#include "base/app.h"
#include "yremote/base/ident.h"

#include <stddef.h>

const yb_app_info YB_APP = { "kitviewer", "Kit Viewer", "KITVIEWER_", ".kitviewer", "org.example.kitviewer", "0.0.0" };
const yr_ident yremote_ident = { "kitviewer", "Kit Viewer", "org.example.kitviewer", NULL, 0 };
