// The smallest app with the kit: it asks its program for a one-time grant (Grants.swift), goes in with it, shows the picture
// and the files, says which no it was, and gets another grant when one is wanted.
import RemoteFiles
import RemoteScreen
import SwiftUI

@main struct ViewerApp: App {
    init() { try? FileManager.default.removeItem(at: RemoteFiles.uploads) }
    var body: some Scene { WindowGroup { FirstPage() } }
}

/// One computer gone to: how, and what of the kit's is alive for it.
@MainActor final class Visit: ObservableObject, Identifiable {
    enum Kind: String, CaseIterable { case watch = "Watch", work = "Work", files = "Files only" }
    let kind: Kind, session: RemoteSession, files: RemoteFiles
    @Published var error = ""
    private let grants: Grants

    /// What each way asks for: only what it needs.
    private static func perms(_ k: Kind) -> RemotePerms {
        switch k { case .watch: [.view]; case .work: [.view, .control, .clipboard, .audio, .put, .files]; case .files: [.view, .put, .files] }
    }
    init(_ k: Kind, _ g: Grants, used: Bool = false) async throws {
        kind = k
        grants = g
        let grant = try await g.get(Self.perms(k), used: used)
        session = try RemoteSession(grant: grant, name: UIDevice.current.name, dir: URL.applicationSupportDirectory.appending(path: "remote"),
                                    need: k == .watch ? .view : .files, toolsOnly: k == .files)
        files = remoteFiles(session)
    }
    /// The connection was lost, or the grant was no good: another one.
    func another() async {
        do { try session.regrant(try await grants.get(Self.perms(kind))); error = "" } catch { self.error = error.localizedDescription }
    }
}

struct FirstPage: View {
    @AppStorage("server") private var server = ""        // (or launched with -server URL)
    @State private var visit: Visit?
    @State private var error = ""
    @State private var busy = false

    var body: some View {
        Form {
            Section("The address grant-server.py printed") {
                TextField("http://127.0.0.1:7300/.../grant", text: $server).autocorrectionDisabled().textInputAutocapitalization(.never).accessibilityIdentifier("server")
            }
            Section {
                ForEach(Visit.Kind.allCases, id: \.self) { k in Button(k.rawValue) { go(k) }.accessibilityIdentifier(k.rawValue) }
                Button("A grant used before") { go(.work, used: true) }.accessibilityIdentifier("used")
            }
            .disabled(busy)
            if !error.isEmpty { Text(error).foregroundStyle(.red).accessibilityIdentifier("error") }
        }
        .fullScreenCover(item: $visit) { v in VisitPage(visit: v, session: v.session, files: v.files) { v.session.close(); visit = nil } }
    }
    private func go(_ k: Visit.Kind, used: Bool = false) {
        guard let u = URL(string: server) else { return }
        busy = true
        Task {
            do { visit = try await Visit(k, Grants(server: u), used: used); error = "" } catch { self.error = error.localizedDescription }
            busy = false
        }
    }
}

struct VisitPage: View {
    @ObservedObject var visit: Visit
    @ObservedObject var session: RemoteSession
    @ObservedObject var files: RemoteFiles
    let close: () -> Void
    @State private var inFiles = false
    @Environment(\.scenePhase) private var phase
    @State private var left: Date?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            if session.picture { RemoteScreen(session, words: boardWords, front: !inFiles).ignoresSafeArea() }
            switch session.state {
            case .refused: refused
            case .live where session.picture && !session.seen, .connecting, .asking: ProgressView().tint(.white)
            default: EmptyView()
            }
        }
        .safeAreaInset(edge: .top) { bar }
        .sheet(isPresented: $inFiles) { FilesPage(files: files, session: session, name: session.hostName) { inFiles = false } }
        .onChange(of: session.state, initial: true) { _, s in if s == .live, visit.kind == .files { inFiles = true } }
        .onChange(of: session.wantsGrant) { _, on in if on { Task { await visit.another() } } }
        .onChange(of: phase) { _, p in
            if p == .background { left = .now; session.away() } else if p == .active, let l = left { left = nil; session.back(after: Date.now.timeIntervalSince(l)) }
        }
    }
    private var bar: some View {
        HStack(spacing: 18) {
            Button("Close", action: close).accessibilityIdentifier("close")
            Text(status).font(.footnote).foregroundStyle(.white).lineLimit(1).accessibilityIdentifier("status")
            Spacer()
            if session.files {
                Button("Send a note", systemImage: "note.text") { sendNote() }.accessibilityIdentifier("note")
                Button("Files", systemImage: "folder") { inFiles = true }.accessibilityIdentifier("files")
            }
            if session.acts { Button("Keyboard", systemImage: "keyboard") { session.keyboard.toggle() }.accessibilityIdentifier("keyboard") }
        }
        .labelStyle(.iconOnly).padding(.horizontal).padding(.vertical, 8).background(.black)
    }
    private var status: String {
        if !visit.error.isEmpty { return visit.error }
        switch session.state {
        case .connecting, .asking: return "Connecting"
        case .live: return session.picture ? (session.seen ? (session.canControl ? "Live" : "Live, only watched") : "Waiting for the picture") : "Connected"
        case .refused: return "Refused"
        case .closed: return "Closed"
        }
    }
    private var refused: some View {
        VStack(spacing: 16) {
            Text(why).multilineTextAlignment(.center).accessibilityIdentifier("why")
            if session.refused.another { Button("Another grant") { Task { await visit.another() } }.buttonStyle(.borderedProminent).accessibilityIdentifier("another") }
        }
        .padding(24).background(.background, in: .rect(cornerRadius: 16)).padding()
    }
    private var why: String {
        switch session.refused {
        case .none, .other: "The computer said no: \(session.why)"
        case .grant: "The computer does not know this grant."
        case .expired: "The grant came too late."
        case .used: "The grant was used before."
        case .key: "The grant is for another device."
        case .perms: "The grant does not let what this needs."
        case .screen: "The computer's system does not let its screen be recorded."
        case .full: "Too many are connected to that computer."
        }
    }
    /// A file of this app's own, into the folder that is open there, else its Downloads.
    private func sendNote() {
        let f = URL.temporaryDirectory.appending(path: "note.txt")
        guard (try? "written on the phone\n".write(to: f, atomically: true, encoding: .utf8)) != nil else { return }
        files.upload([f], to: files.folder ?? "")
    }
}
