// What the files pages say. The kit has no text of its own: the app gives each word, in the language it is in, by a when over
// these (one added here does not compile there until it has it). In quotes: how the examples say it; a[0], a[1]: what goes in.
package best.yai.yremote.files

fun interface FilesWords { fun word(w: FilesWord, a: Array<out String>): String }

enum class FilesWord {
    // the pages
    OK, CANCEL, DONE, RETRY, BACK, MENU,                 // BACK, MENU: read out, the two buttons have pictures
    FILES_NOT_GRANTED, NOT_GRANTED_D,                    // "Files are not allowed", and a line on who can change that
    PLACES, DISKS,                                       // two headings: the person's folders, the drives
    PLACE_HOME, PLACE_DESKTOP, PLACE_DOCUMENTS, PLACE_DOWNLOADS,
    ROOM,                                                // a[0] free: "12 GB free"
    FOLDER_EMPTY,
    LEFT_OUT,                                            // a[0] more are not shown
    HIDDEN, RELOAD,                                      // "Show hidden files", "Reload"
    SELECT, SELECT_N,                                    // "Select"; a[0] selected
    NEW_FOLDER, RENAME, NAME,                            // NAME: the field's
    TRASH, TRASH_ASK, TRASH_FAILED,                      // "Move to Trash"; a[0] items?; a[0] failed: a[1]
    DOWNLOAD, UPLOAD, UPLOAD_FILES, UPLOAD_PHOTOS,       // UPLOAD: the heading over the two ways
    // what is being moved
    TRANSFERS, TRANSFERS_EMPTY, TRANSFERS_CLEAR, TRANSFERS_WHERE,    // TRANSFERS_WHERE: where the downloads are on this device
    PAUSE, RESUME, SHOW, SHARE,
    TK_WAITING, TK_PAUSED, TK_LOCKED, TK_LOST,           // TK_LOCKED: waits because the computer is locked; TK_LOST: for the connection
    TK_DONE, TK_STOPPED, TK_SOME_FAILED, TK_FAILED,      // a[0]: how many; why
    TK_ASK, TK_OVER, TK_BOTH, TK_SKIP,                   // "a[0] are there already", then "Replace", "Keep both", "Skip"
    FILES_FULL,                                          // no more transfers at once
    // why something did not go
    FS_NOENT, FS_DENIED, FS_EXISTS, FS_LINK, FS_KIND, FS_NAME, FS_FULL, FS_NOTRASH,
    FS_BUSY, FS_LOCKED, FS_REFUSED, FS_SLOW, FS_UNAVAILABLE, FS_LOST, FS_IO,
    TW_BAD, TW_CHANGED, TW_MANY,                         // the file came damaged; changed meanwhile; too many in the folder
}
