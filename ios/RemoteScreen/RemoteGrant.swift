// In by a one-time grant (libyremote docs/grants.md; docs/interface.md here): the app's own program at that computer had the
// grant made and handed the "give" message over; what is in it is the engine's to read.
import Foundation
import YRemoteEngine

/// The engine's own start: RemoteSession(grant:) does it; an app that calls the engine otherwise does it first.
public enum RemoteEngine {
    private static let once: Void = yremote_kit_start()
    public static func start() { _ = once }
}

/// give: the message, its bytes as they came. platform: the platform's config, to go there by number (nil: straight only).
/// host: the address the app reaches that computer at, to go there straight (nil: by number only). By number when it can.
public struct RemoteGrant {
    public var give: Data, platform: Data?, host: String?
    public init(give: Data, platform: Data? = nil, host: String? = nil) { self.give = give; self.platform = platform; self.host = host }

    /// The struct the engine takes, lent for the call.
    func way<R>(_ body: (UnsafePointer<yr_phone_way>) -> R) -> R {
        [UInt8](give).withUnsafeBytes { g in
            [UInt8](platform ?? Data()).withUnsafeBytes { p in
                (host ?? "").withCString { h in
                    var w = yr_phone_way()
                    w.give = g.bindMemory(to: CChar.self).baseAddress
                    w.give_len = g.count
                    if platform != nil { w.platform_json = p.bindMemory(to: CChar.self).baseAddress; w.platform_len = p.count }
                    if host != nil { w.host = h }
                    return body(&w)
                }
            }
        }
    }
}

/// Which no it is (YR_NO_*, viewer.h), when the state is refused.
public enum RemoteRefusal: Int32 {
    case none = 0
    case other          // why has the computer's word
    case grant          // the computer does not know the grant
    case expired        // it came too late
    case used           // it was used before
    case key            // it was made for another device
    case perms          // it lets less than `need`
    case screen         // the computer's system does not let its screen be recorded; the files work without
    case full           // too many are connected there
    /// Another grant helps.
    public var another: Bool { switch self { case .grant, .expired, .used, .key, .perms: true; default: false } }
}

/// What a grant may let (YR_PERM_*, proto/caps.h).
public struct RemotePerms: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let view = RemotePerms(rawValue: UInt32(YR_PERM_VIEW)), control = RemotePerms(rawValue: UInt32(YR_PERM_CONTROL))
    public static let clipboard = RemotePerms(rawValue: UInt32(YR_PERM_CLIP)), audio = RemotePerms(rawValue: UInt32(YR_PERM_AUDIO))
    /// Files sent into the computer's Downloads (put); its disks looked through and files moved (files).
    public static let put = RemotePerms(rawValue: UInt32(YR_PERM_FILE)), files = RemotePerms(rawValue: UInt32(YR_PERM_FS))
}

extension RemoteSession {
    /// name: this device's, seen at the computer. dir: a folder of the app's for the engine (its identity on a platform; kept,
    /// not backed up). need: of no use without these: less is refused (.perms). toolsOnly: no picture, only the files
    /// (showPicture brings it). stay: when another grant is needed later (the connection was lost, the picture asked for), the
    /// session waits (wantsGrant) for regrant instead of ending. Throws when the give is a no or no way leads there.
    public convenience init(grant: RemoteGrant, name: String, dir: URL, need: RemotePerms = [], sound: Bool = true, toolsOnly: Bool = false, stay: Bool = true) throws {
        RemoteEngine.start()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try self.init(sound: sound, toolsOnly: toolsOnly) { c, err, cap in
            grant.way { w in
                name.withCString { n in
                    dir.path.withCString { d in
                        c.way = w
                        c.name = n
                        c.data_dir = d
                        c.need = need.rawValue
                        c.regrant = stay
                        return yr_phone_open(&c, err, cap)
                    }
                }
            }
        }
    }

    /// Another grant: when wantsGrant, after a refusal, or one that lets more. What is being moved goes on.
    public func regrant(_ g: RemoteGrant) throws {
        guard let p else { return }
        var err = [CChar](repeating: 0, count: 256)
        if !g.way({ yr_phone_regrant(p, $0, &err, err.count) }) { throw RemoteSession.said(err) }
        look()
    }
}
