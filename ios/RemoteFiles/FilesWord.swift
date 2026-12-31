// What the files pages say. The kit has no text of its own: the app gives each word, in the language it is in, by a switch
// over these (one added here does not compile there until it has it). In quotes: how the examples say it.

public enum FilesWord {
    // the pages
    case ok, cancel, done, retry
    case filesNotGranted, notGrantedD          // "Files are not allowed", and a line on who can change that
    case places, disks                         // two headings: the person's folders, the drives
    case placeHome, placeDesktop, placeDocuments, placeDownloads
    case room(String)                          // "12 GB free"
    case folderEmpty
    case leftOut(String)                       // a number: "12 more are not shown"
    case hidden, reload                        // "Show hidden files", "Reload"
    case select, selectN(String)               // "Select", "3 selected"
    case newFolder, rename, name               // name: the field's
    case trash, trashAsk(String), trashFailed(String, String)      // "Move to Trash"; "Move 3 items to the Trash?"; how many failed, why
    case download, upload, uploadFiles, uploadPhotos               // upload: the heading over the two ways
    // what is being moved
    case transfers, transfersEmpty, transfersClear, transfersWhere // transfersWhere: where the downloads are on this device
    case pause, resume, show
    case tkWaiting, tkPaused, tkLocked, tkLost // tkLocked: waits because the computer is locked; tkLost: for the connection
    case tkDone, tkStopped, tkSomeFailed(String), tkFailed(String)
    case tkAsk(String), tkOver, tkBoth, tkSkip // "3 are there already", then "Replace", "Keep both", "Skip"
    case filesFull                             // no more transfers at once
    // why something did not go
    case fsNoent, fsDenied, fsExists, fsLink, fsKind, fsName, fsFull, fsNotrash
    case fsBusy, fsLocked, fsRefused, fsSlow, fsUnavailable, fsLost, fsIo
    case twBad, twChanged, twMany              // the file came damaged; changed meanwhile; too many in the folder
}
