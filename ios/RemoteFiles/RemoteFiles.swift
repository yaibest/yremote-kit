// The other computer's files and what is being moved (libyremote viewer.h yr_viewer_fs, _put, _get, session/tasks.h) for
// SwiftUI, of a session of RemoteScreen's. The rules (what goes where, what is asked, going on after a broken connection) are the engine's.
import Foundation
import RemoteScreen
import SwiftUI
import UniformTypeIdentifiers
import YRemoteEngine

struct RemoteEntry: Identifiable, Hashable {
    var id: String { name }
    let name: String, folder: Bool, link: Bool, hidden: Bool, usable: Bool, size: UInt64, date: Date?
}
struct RemotePlace: Identifiable, Hashable { var id: String { path }; let kind: UInt8, path: String, name: String, size: UInt64, room: UInt64 }
struct RemoteFolder { var entries = [RemoteEntry](), status: UInt8 = 0, loading = true, left = 0 }

public struct Moving: Identifiable {
    public let id: UInt32, out: Bool, state: Int32, held: UInt32, why: UInt8, name: String, dir: String, now: String
    let sources: UInt32, files: UInt32, filesAll: UInt32, bytes: UInt64, bytesAll: UInt64, failed: UInt32, conflicts: UInt32, rate: UInt32
    public var going: Bool { state < Int32(YR_TK_DONE) }
    /// What was downloaded, when it is there.
    public var file: URL? {
        guard !out, state == Int32(YR_TK_DONE), !dir.isEmpty else { return nil }
        let u = URL(fileURLWithPath: dir).appendingPathComponent(name)
        return FileManager.default.fileExists(atPath: u.path) ? u : nil
    }
}

/// One for each session, made with it; the session's onFiles and onTasks are its own from then on.
@MainActor public final class RemoteFiles: ObservableObject {
    @Published private(set) var places = [RemotePlace]()
    @Published private(set) var placesStatus: UInt8 = 0
    @Published private(set) var folders = [String: RemoteFolder]()
    @Published public private(set) var moving = [Moving]()
    @Published var path = [String]()             // the folders gone into, whole paths
    @Published var said = ""
    /// The folder that is open there, its whole path; nil: none is.
    public var folder: String? { path.last }
    let session: RemoteSession
    let downloads: URL
    private let words: (FilesWord) -> String

    private enum Ask { case places, list(String), act(String, String) /* the folder, the name */ , trash(String, Int) /* the folder, which round */ }
    private var asks = [UInt32: Ask]()
    private var rounds = [Int: (left: Int, failed: Int, why: UInt8)](), round = 0
    private var lent = [UInt32: [() -> Void]]()   // what a task's end gives back: a file's access, a copy made for it

    /// Copies of what was picked in Photos, until they are sent: an app removes the folder when it starts (a run before may
    /// have ended in the middle).
    public nonisolated static let uploads = FileManager.default.temporaryDirectory.appendingPathComponent("uploads", isDirectory: true)

    /// words: the app's (FilesWord). downloads: where files from the computer are put, the app's Documents when not said (seen
    /// in the Files app with UIFileSharingEnabled). folder: one of the computer's to begin in, its whole path.
    public init(_ s: RemoteSession, downloads: URL? = nil, folder: String? = nil, words: @escaping (FilesWord) -> String) {
        session = s
        self.words = words
        self.downloads = downloads ?? FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        if let folder { path = [folder] }
        s.onFiles = { [weak self] r in self?.answer(r) }
        s.onTasks = { [weak self] in self?.look() }
    }

    // MARK: looking around

    func loadPlaces() {
        guard places.isEmpty, let v = session.viewer else { return }
        let r = yr_viewer_fs(v, UInt8(YR_FS_PLACES), "", nil)
        if r != 0 { asks[r] = .places } else { placesStatus = UInt8(YR_FS_BUSY) }
    }
    func load(_ dir: String) {
        guard let v = session.viewer else { return }
        let r = yr_viewer_fs(v, UInt8(YR_FS_LIST), dir, nil)
        var f = folders[dir] ?? RemoteFolder()
        f.loading = r != 0
        if r == 0 { f.status = UInt8(YR_FS_BUSY) } else { asks[r] = .list(dir); fresh.insert(r) }
        folders[dir] = f
    }
    private var fresh = Set<UInt32>()            // a listing whose first part has not come
    /// The connection is back: what is there now.
    func again() {
        asks.removeAll()
        fresh.removeAll()
        if places.isEmpty { loadPlaces() }
        if let d = path.last { load(d) }
        look()
    }

    private func answer(_ r: yr_fs_reply) {
        guard r.status != UInt8(YR_FS_SLOW), let a = asks[r.req] else { return }
        var r = r, at = 0
        if !r.more { asks[r.req] = nil }
        switch a {
        case .places:
            var p = yr_fs_place(), got = [RemotePlace]()
            while r.status == 0, yr_fs_place_next(&r, &at, &p) { got.append(RemotePlace(kind: p.kind, path: text(p.path, p.path_len), name: text(p.name, p.name_len), size: p.size, room: p.room)) }
            places = got
            placesStatus = r.status
        case .list(let dir):
            var f = folders[dir] ?? RemoteFolder()
            if fresh.remove(r.req) != nil { f.entries = []; f.left = 0 }
            f.status = r.status
            var e = yr_fs_entry()
            f.entries.reserveCapacity(f.entries.count + Int(r.n))
            while r.status == 0, yr_fs_entry_next(&r, &at, &e) {
                let link = e.kind == UInt8(YR_FE_LINK), flags = Int(e.flags)
                f.entries.append(RemoteEntry(name: text(e.name, e.name_len), folder: e.kind == UInt8(YR_FE_DIR) || (link && flags & YR_FE_TODIR != 0),
                                             link: link, hidden: flags & YR_FE_HIDDEN != 0, usable: flags & YR_FE_BAD == 0,
                                             size: e.size, date: e.mtime > 0 ? Date(timeIntervalSince1970: TimeInterval(e.mtime)) : nil))
            }
            if !r.more {
                f.loading = false
                f.left += Int(r.left_out)
                f.entries.sort { $0.folder != $1.folder ? $0.folder : $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            }
            folders[dir] = f
        case .act(let dir, let name):
            if r.status != 0 { said = "\(name): \(why(r.status))" }
            load(dir)
        case .trash(let dir, let k):
            guard var t = rounds[k] else { return }
            t.left -= 1
            if r.status != 0 { t.failed += 1; t.why = r.status }
            rounds[k] = t.left > 0 ? t : nil
            if t.left == 0 {
                if t.failed > 0 { said = w(.trashFailed("\(t.failed)", why(t.why))) }
                load(dir)
            }
        }
    }
    private func text(_ p: UnsafePointer<CChar>?, _ n: Int) -> String {
        p.map { String(decoding: UnsafeRawBufferPointer(start: $0, count: n), as: UTF8.self) } ?? ""
    }

    static func join(_ dir: String, _ name: String) -> String {
        var b = [CChar](repeating: 0, count: Int(YR_FS_PATH) + 1)
        yr_fs_join(&b, b.count, dir, name)
        return String(cString: b)
    }
    static func base(_ path: String) -> String { path.withCString { String(cString: yr_fs_base($0)) } }

    // MARK: working on them

    private func act(_ op: Int, _ path: String, _ arg: String?, in dir: String, name: String) {
        guard let v = session.viewer else { return }
        let r = yr_viewer_fs(v, UInt8(op), path, arg)
        if r != 0 { asks[r] = .act(dir, name) } else { said = why(UInt8(YR_FS_BUSY)) }
    }
    func newFolder(_ dir: String, _ name: String) { act(YR_FS_MKDIR, Self.join(dir, name), nil, in: dir, name: name) }
    func rename(_ dir: String, _ name: String, to new: String) { act(YR_FS_RENAME, Self.join(dir, name), new, in: dir, name: name) }

    private var trashing: Task<Void, Never>?
    func trash(_ dir: String, _ names: [String]) {
        guard !names.isEmpty else { return }
        round += 1
        let k = round
        rounds[k] = (names.count, 0, 0)
        trashing = Task { [weak self] in          // (the engine takes a few dozen requests at once: the rest wait here)
            for n in names {
                while let s = self, s.asks.count >= 32, s.rounds[k] != nil { try? await Task.sleep(for: .milliseconds(30)) }
                guard let s = self, let v = s.session.viewer, s.rounds[k] != nil else { return }
                let r = yr_viewer_fs(v, UInt8(YR_FS_TRASH), Self.join(dir, n), nil)
                if r != 0 { s.asks[r] = .trash(dir, k) }
                else if var t = s.rounds[k] { t.left -= 1; t.failed += 1; t.why = UInt8(YR_FS_BUSY); s.rounds[k] = t }
            }
        }
    }

    // MARK: moving them

    private var tasks: OpaquePointer? { session.viewer.flatMap { yr_viewer_tasks($0) } }

    private func withPaths<R>(_ p: [String], _ body: (UnsafePointer<UnsafePointer<CChar>?>) -> R) -> R {
        let c = p.map { strdup($0) }
        defer { c.forEach { free($0) } }
        return c.map { UnsafePointer($0) }.withUnsafeBufferPointer { body($0.baseAddress!) }
    }
    public func download(_ dir: String, _ names: [String]) {
        guard let v = session.viewer, !names.isEmpty else { return }
        let id = withPaths(names.map { Self.join(dir, $0) }) { yr_viewer_get(v, $0, Int32(names.count), downloads.path) }
        if id == 0 { said = w(.filesFull) }
        look()
    }
    /// Files of this device into a folder over there. after: called once the task ends.
    public func upload(_ urls: [URL], to dir: String, after: [() -> Void] = []) {
        guard let v = session.viewer, !urls.isEmpty else { after.forEach { $0() }; return }
        let id = withPaths(urls.map(\.path)) { yr_viewer_put(v, $0, Int32(urls.count), dir) }
        if id == 0 { said = w(.filesFull); after.forEach { $0() } } else { lent[id] = after; into[id] = dir }
        look()
    }
    private var into = [UInt32: String]()        // uploads: the folder looked at again at the end
    private var listed = Set<UInt32>()           // tasks the engine told of: one just given to it is not among its yet

    func look() {
        guard let t = tasks else { return }
        var i = [yr_task_info](repeating: yr_task_info(), count: Int(YR_TASKS_KEEP))
        let n = Int(yr_tasks_list(t, &i, Int32(i.count)))
        moving = i[..<n].reversed().map { x in
            Moving(id: x.id, out: x.out, state: x.state, held: x.held, why: x.why, name: cText(x.name), dir: cText(x.dir), now: cText(x.now), sources: x.sources,
                   files: x.files, filesAll: x.files_all, bytes: x.bytes, bytesAll: x.bytes_all, failed: x.failed, conflicts: x.conflicts, rate: x.rate)
        }
        let going = Set(moving.filter(\.going).map(\.id))
        listed.formUnion(moving.map(\.id))
        for id in lent.keys where listed.contains(id) && !going.contains(id) { lent.removeValue(forKey: id)?.forEach { $0() } }
        for id in into.keys where listed.contains(id) && !going.contains(id) { if let d = into.removeValue(forKey: id), d == path.last { load(d) } }
    }
    /// Something is being moved: closing the session now would end it.
    public var busy: Bool { moving.contains(where: \.going) }
    func pause(_ m: Moving, _ on: Bool) { yr_tasks_pause(tasks, m.id, on); look() }
    func stop(_ m: Moving) { yr_tasks_stop(tasks, m.id, UInt8(YR_TW_REFUSED)); look() }
    func answer(_ m: Moving, _ how: Int) { yr_tasks_answer(tasks, m.id, UInt8(how)); look() }
    func forgetEnded() { yr_tasks_forget(tasks, 0); look() }
}

extension RemoteFiles {
    func w(_ x: FilesWord) -> String { words(x) }

    func title(_ p: RemotePlace) -> String {
        switch Int(p.kind) {
        case YR_PLACE_HOME: w(.placeHome)
        case YR_PLACE_DESKTOP: w(.placeDesktop)
        case YR_PLACE_DOCUMENTS: w(.placeDocuments)
        case YR_PLACE_DOWNLOADS: w(.placeDownloads)
        default: p.name.isEmpty ? p.path : p.name
        }
    }
    func why(_ s: UInt8) -> String {
        switch Int(s) {
        case YR_FS_NOENT: w(.fsNoent)
        case YR_FS_DENIED: w(.fsDenied)
        case YR_FS_EXISTS: w(.fsExists)
        case YR_FS_LINK: w(.fsLink)
        case YR_FS_KIND: w(.fsKind)
        case YR_FS_NAME: w(.fsName)
        case YR_FS_FULL: w(.fsFull)
        case YR_FS_NOTRASH: w(.fsNotrash)
        case YR_FS_BUSY: w(.fsBusy)
        case YR_FS_LOCKED: w(.fsLocked)
        case YR_FS_REFUSED: w(.fsRefused)
        case YR_FS_SLOW: w(.fsSlow)
        case YR_FS_UNAVAILABLE: w(.fsUnavailable)
        case YR_FS_LOST: w(.fsLost)
        default: w(.fsIo)
        }
    }
    func taskWhy(_ s: UInt8) -> String {
        switch Int(s) {
        case YR_TW_REFUSED: w(.fsRefused)
        case YR_TW_DENIED: w(.fsDenied)
        case YR_TW_LINK: w(.fsLink)
        case YR_TW_FULL: w(.fsFull)
        case YR_TW_BAD: w(.twBad)
        case YR_TW_NAME: w(.fsName)
        case YR_TW_KIND: w(.fsKind)
        case YR_TW_GONE: w(.fsNoent)
        case YR_TW_CHANGED: w(.twChanged)
        case YR_TW_MANY: w(.twMany)
        default: w(.fsIo)
        }
    }
}

/// A char array of the engine's.
private func cText<T>(_ v: T) -> String { withUnsafeBytes(of: v) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) } }

/// A picture or a film from Photos, copied to where it is sent from.
struct PickedMedia: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .item) { got in
            let d = RemoteFiles.uploads.appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
            let to = d.appendingPathComponent(got.file.lastPathComponent)
            try FileManager.default.copyItem(at: got.file, to: to)
            return PickedMedia(url: to)
        }
    }
}
