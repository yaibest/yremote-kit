// How this app gets a grant: from grant-server.py. A real one asks its own program at that computer over the channel the two
// have already, and hands the "give" on as it came.
import Foundation
import RemoteScreen

struct Grants {
    let server: URL

    func get(_ perms: RemotePerms, used: Bool = false) async throws -> RemoteGrant {
        let (data, answer) = try await URLSession.shared.data(from: server.appending(queryItems: [used ? .init(name: "again", value: "1") : .init(name: "perms", value: "\(perms.rawValue)")]))
        guard (answer as? HTTPURLResponse)?.statusCode == 200, let o = try JSONSerialization.jsonObject(with: data) as? [String: Any], let give = o["give"] as? [String: Any] else {
            throw CocoaError(.coderReadCorrupt)
        }
        let platform = o["platform"] as? [String: Any]
        return RemoteGrant(give: try JSONSerialization.data(withJSONObject: give), platform: try platform.map { try JSONSerialization.data(withJSONObject: $0) }, host: server.host())
    }
}
