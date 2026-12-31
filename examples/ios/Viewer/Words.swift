// The kit's words in this app's language (here: English). The switch has every one: a word added to the kit stops the build here.
import Foundation
import RemoteFiles
import RemoteScreen

/// (the shortcuts in the order of YR_SC_*, libyremote viewer/keypad.h)
let boardWords = BoardWords(pages: ["Type", "Shortcuts", "Keys"], hide: "Hide the keyboard",
    shortcuts: ["Copy", "Paste", "Cut", "Undo", "Redo", "Select all", "Save", "Find", "Switch app", "All windows", "Desktop", "New tab", "Close", "Quit",
                "Full screen", "Reload", "Screenshot", "Tasks", "Start", "Input method"])

/// (-folder PATH: begun in that folder of the computer's; the tests')
@MainActor func remoteFiles(_ s: RemoteSession) -> RemoteFiles { RemoteFiles(s, folder: UserDefaults.standard.string(forKey: "folder"), words: word) }

private func word(_ w: FilesWord) -> String {
    switch w {
    case .ok: "OK"
    case .cancel: "Cancel"
    case .done: "Done"
    case .retry: "Try again"
    case .filesNotGranted: "Files are not allowed"
    case .notGrantedD: "The grant this app came with does not include them."
    case .places: "Folders"
    case .disks: "Disks"
    case .placeHome: "Home"
    case .placeDesktop: "Desktop"
    case .placeDocuments: "Documents"
    case .placeDownloads: "Downloads"
    case .room(let n): "\(n) free"
    case .folderEmpty: "Nothing in this folder"
    case .leftOut(let n): "\(n) more are not shown"
    case .hidden: "Show hidden files"
    case .reload: "Reload"
    case .select: "Select"
    case .selectN(let n): "\(n) selected"
    case .newFolder: "New folder"
    case .rename: "Rename"
    case .name: "Name"
    case .trash: "Move to Trash"
    case .trashAsk(let n): "Move \(n) to the Trash?"
    case .trashFailed(let n, let why): "\(n) could not be moved to the Trash: \(why)"
    case .download: "Download"
    case .upload: "Send here"
    case .uploadFiles: "From Files"
    case .uploadPhotos: "From Photos"
    case .transfers: "Transfers"
    case .transfersEmpty: "No transfers"
    case .transfersClear: "Clear"
    case .transfersWhere: "Downloads are in the Files app: On My iPhone > Kit Viewer."
    case .pause: "Pause"
    case .resume: "Go on"
    case .show: "Show"
    case .tkWaiting: "Waiting"
    case .tkPaused: "Paused"
    case .tkLocked: "Waits: the computer is locked"
    case .tkLost: "Waits for the connection"
    case .tkDone: "Done"
    case .tkStopped: "Stopped"
    case .tkSomeFailed(let n): "Done, \(n) failed"
    case .tkFailed(let why): "Failed: \(why)"
    case .tkAsk(let n): "\(n) are there already"
    case .tkOver: "Replace"
    case .tkBoth: "Keep both"
    case .tkSkip: "Skip"
    case .filesFull: "Too many transfers at once"
    case .fsNoent: "It is not there any more"
    case .fsDenied: "Not allowed"
    case .fsExists: "There is one of that name"
    case .fsLink: "It is behind a link"
    case .fsKind: "Not a file or a folder"
    case .fsName: "The name is not possible there"
    case .fsFull: "The disk is full"
    case .fsNotrash: "There is no Trash there"
    case .fsBusy: "The computer is busy"
    case .fsLocked: "The computer is locked"
    case .fsRefused: "The computer does not allow it"
    case .fsSlow: "It takes long"
    case .fsUnavailable: "The computer cannot do it now"
    case .fsLost: "The connection was lost"
    case .fsIo: "The disk could not be read or written"
    case .twBad: "It arrived damaged"
    case .twChanged: "It changed meanwhile"
    case .twMany: "Too many files"
    }
}
