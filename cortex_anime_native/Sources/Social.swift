import SwiftUI
import UIKit
import PhotosUI

// MARK: - 7.1: friends, public profiles and a real message screen
//
// The old screen asked for a username before it would show anything, then polled one conversation.
// This version is a conversation: a list of threads with previews and unread counts, a thread with
// day separators, delivery states and delete, and a friend list that can start a chat in one tap.
// The server grew three endpoints for it (threads / read / delete) — see deployment-messages-v2.

struct SocialUser: Identifiable, Hashable {
    let id: Int
    let name: String
    let avatar: String?

    init?(_ r: [String: Any]) {
        guard let id = r["id"] as? Int ?? r["requester_id"] as? Int,
              let name = r["username"] as? String else { return nil }
        self.id = id; self.name = name; avatar = r["avatar"] as? String
    }
}

// MARK: - Friends

// MARK: - 4.1.3 fókusz-mód chat

// 4.1.3: a beszélgetés most fullScreenCover-ben nyílik — KÜLÖN rétegben, a tab-sáv fölé.
// iOS 26-on a gyökér tab-shell safeAreaInset-je nem jutott el a push-olt képernyőkhöz,
// így a VStack-lábas composer a lebegő tab-sáv MÖGÉ került (elfedve). A cover saját
// rétegében a composer fizikailag nem tud eltűnni — és a chat iMessage-stílusú, teljes képernyős.
struct ChatTarget: Identifiable {
    let id = UUID()
    var username: String?
    var group: ChatThread?

    static func dm(_ name: String) -> ChatTarget { ChatTarget(username: name, group: nil) }
    static func grp(_ g: ChatThread) -> ChatTarget { ChatTarget(username: nil, group: g) }
}

@ViewBuilder func chatCoverView(_ target: ChatTarget) -> some View {
    if let name = target.username {
        ChatThreadView(username: name)
    } else if let group = target.group {
        GroupThreadView(group: group)
    }
}

// 4.1.3: chat-fejléc a fókusz-módhoz (bezárás + verzió-jelzés, hogy ránézésre látszódjon a build).
struct ChatFocusHeader: View {
    @Environment(\.dismiss) private var dismiss
    let title: String
    var onCall: (() -> Void)? = nil
    var onMembers: (() -> Void)? = nil
    var onSearch: (() -> Void)? = nil

    private func iconButton(_ system: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: system)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(Color.cortexPurple)
                .frame(width: 34, height: 34)
                .background(Color.white.opacity(0.08), in: Circle())
        }
        .accessibilityLabel(label)
    }

    var body: some View {
        HStack(spacing: 10) {
            Button { dismiss() } label: {
                Image(systemName: "chevron.down")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(Color.cortexText)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
            .accessibilityLabel("Back to chats")
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.subheadline.bold()).lineLimit(1)
                Text("v" + DeviceInfo.version).font(.system(size: 9)).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            if let onSearch { iconButton("magnifyingglass", "Search messages", action: onSearch) }
            if let onCall { iconButton("phone.fill", "Voice call", action: onCall) }
            if let onMembers { iconButton("person.3", "Members", action: onMembers) }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.08)).frame(height: 1) }
    }
}

struct NativeFriends: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var api: APIClient
    @State private var friends: [SocialUser] = []
    @State private var requests: [SocialUser] = []
    @State private var found: [SocialUser] = []
    @State private var search = ""
    @State private var error: String?
    @State private var busy = false
    @State private var loading = true
    // 4.1.3: fókusz-mód chat megnyitás.
    @State private var chatTarget: ChatTarget?

    var body: some View {
        List {
            if !api.signedIn, api.sessionValidated || !api.hasStoredSession {
                NativeEmpty(title: "Sign in to connect",
                            detail: "Friend requests and messages need an account. Create one from Profile.",
                            icon: "person.2")
                    .listRowBackground(Color.clear)
            } else {
                Section("Find people") {
                    HStack(spacing: 8) {
                        TextField("Username", text: $search)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .textFieldStyle(.roundedBorder)
                        Button("Search") { Task { await find() } }
                            .disabled(search.isEmpty || busy)
                            .frame(minHeight: 44)
                    }
                    ForEach(found) { person in
                        HStack(spacing: 10) {
                            personRow(person)
                            Button("Add") { Task { await command("/api/friends/request", body: ["username": person.name]) } }
                                .buttonStyle(.bordered)
                        }
                    }
                }
                if !requests.isEmpty {
                    Section("Requests") {
                        ForEach(requests) { person in
                            HStack(spacing: 10) {
                                personRow(person)
                                Button("Accept") { Task { await command("/api/friends/accept", body: ["requesterId": person.id]) } }
                                    .buttonStyle(.borderedProminent)
                                Button("Ignore", role: .destructive) { Task { await remove(person) } }
                                    .buttonStyle(.bordered)
                            }
                        }
                    }
                }
                Section("Friends · \(friends.count)") {
                    if friends.isEmpty {
                        Text(loading ? "Loading…" : "No friends yet — search a username above.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    ForEach(friends) { person in
                        Button {
                            chatTarget = ChatTarget.dm(person.name)
                        } label: {
                            HStack(spacing: 10) {
                                NativeAvatar(raw: person.avatar).frame(width: 38, height: 38)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(person.name).font(.subheadline.bold())
                                    Text("Tap to open the chat").font(.caption2).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "bubble.left.fill")
                                    .font(.system(size: 13)).foregroundStyle(Color.cortexPurple)
                            }
                        }
                        .buttonStyle(.plain)
                        .swipeActions { Button("Remove", role: .destructive) { Task { await remove(person) } } }
                    }
                }
                if let error { Section { ErrorNotice(text: error) } }
            }
        }
        .navigationTitle("Friends")
        .task { await load() }
        .refreshable { await load() }
        .fullScreenCover(item: $chatTarget) { chatCoverView($0) }
    }

    private func personRow(_ person: SocialUser) -> some View {
        NavigationLink { NativePublicProfile(id: person.id) } label: {
            HStack(spacing: 10) {
                NativeAvatar(raw: person.avatar).frame(width: 38, height: 38)
                Text(person.name).font(.subheadline.bold())
                Spacer()
            }
        }
    }

    private func load() async {
        guard await api.ensureSession() else { loading = false; return }
        do {
            // 4.1.1: a két kérés párhuzamosan megy — felezi a várakozást.
            async let a = api.json("/api/friends")
            async let b = api.json("/api/friends/requests")
            friends = ((try await a)["friends"] as? [[String: Any]] ?? []).compactMap(SocialUser.init)
            requests = ((try await b)["requests"] as? [[String: Any]] ?? []).compactMap(SocialUser.init)
            error = nil
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
        loading = false
    }

    private func find() async {
        busy = true
        defer { busy = false }
        do {
            let r = try await api.json("/api/user/search", query: ["q": search])
            found = (r["users"] as? [[String: Any]] ?? []).compactMap(SocialUser.init)
            error = nil
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private func command(_ path: String, body: [String: Any]) async {
        busy = true
        defer { busy = false }
        do {
            _ = try await api.json(path, method: "POST", body: body)
            await load()
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private func remove(_ user: SocialUser) async {
        do {
            _ = try await api.json("/api/friends/\(user.id)", method: "DELETE")
            await load()
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Models

struct ChatThread: Identifiable, Hashable {
    let id: Int
    let username: String
    let avatar: String?
    let last: String
    let lastAt: Date?
    let mine: Bool
    let unread: Int
    // 4.1.0: csoportok — a threads-végpont DM-kontraktusa változatlan, csoportnál
    // kind="group" és title jön, a username a title-t tükrözi.
    var kind: String = "dm"
    var title: String? = nil
    var members: Int = 0

    var isGroup: Bool { kind == "group" }
    var display: String { isGroup ? (title ?? "Group") : username }

    init?(_ r: [String: Any]) {
        guard let id = r["id"] as? Int else { return nil }
        kind = r["kind"] as? String ?? "dm"
        title = r["title"] as? String
        let name = (r["username"] as? String) ?? title ?? ""
        guard !name.isEmpty else { return nil }
        self.id = id; username = name
        avatar = r["avatar"] as? String
        last = r["last"] as? String ?? ""
        lastAt = (r["last_at"] as? Int).map { Date(timeIntervalSince1970: TimeInterval($0)) }
        mine = r["mine"] as? Bool ?? false
        unread = r["unread"] as? Int ?? 0
        members = r["members"] as? Int ?? 0
    }
}

struct ChatMessage: Identifiable, Equatable {
    enum Delivery: Equatable { case sending, sent, failed }
    let id: Int
    let text: String
    // 4.1.1: a szerver csak az utolsó ~15 üzenetnél küldi meg a kép-payloadot;
    // a régebbieknél imageRemote=true — placeholder, koppintásra töltjük le.
    var image: String?
    let mine: Bool
    let at: Date?
    var delivery: Delivery = .sent
    // 4.1.0: csoport-üzeneteknél a küldő neve (from_name); DM-nél nil.
    var sender: String? = nil
    var imageRemote: Bool = false
    var imageKind: String? = nil

    var hasImage: Bool { image?.isEmpty == false || imageRemote }
    var isGIF: Bool { image?.hasPrefix("data:image/gif") == true || image?.hasPrefix("https://media.tenor.com/") == true || (image == nil && imageKind == "gif") }
    var isVoice: Bool { image?.hasPrefix("data:audio") == true }

    init?(_ r: [String: Any]) {
        guard let id = r["id"] as? Int else { return nil }
        self.id = id
        text = r["body"] as? String ?? ""
        image = r["image"] as? String
        mine = r["mine"] as? Bool ?? false
        at = (r["created_at"] as? Int).map { Date(timeIntervalSince1970: TimeInterval($0)) }
        sender = r["from_name"] as? String
        imageRemote = (r["hasImage"] as? Bool) == true && image == nil
        imageKind = r["imageKind"] as? String
    }

    init(pending text: String, image: String? = nil) {
        id = -Int(Date().timeIntervalSince1970 * 1000)
        self.text = text
        self.image = image
        mine = true
        at = Date()
        delivery = .sending
    }
}

/// Animated GIF from a data URL. UIImage shows only the first frame, so the bubble needs a
/// UIImageView with `animatedImage`; everything else (PNG/JPEG/WebP) goes through Image.
struct ChatImage: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let dataURL: String
    var maxWidth: CGFloat = 210

    private var payload: Data? {
        guard let comma = dataURL.firstIndex(of: ",") else { return nil }
        return Data(base64Encoded: String(dataURL[dataURL.index(after: comma)...]))
    }

    private var isGIF: Bool { dataURL.hasPrefix("data:image/gif") }

    var body: some View {
        if dataURL.hasPrefix("http"), let url = URL(string: dataURL) {
            // 4.1.0: a webes oldalon küldött GIF CDN-URL is lehet — AsyncImage mutatja.
            AsyncImage(url: url) { phase in
                if let img = phase.image {
                    img.resizable().scaledToFill()
                } else {
                    Color.cortexPanel
                }
            }
            .frame(width: maxWidth, height: 150)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        } else if let payload, let image = UIImage(data: payload) {
            if isGIF {
                AnimatedImage(data: payload)
                    .frame(width: maxWidth, height: maxWidth * (image.size.height / max(image.size.width, 1)))
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            } else {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: maxWidth, height: maxWidth * min(1.4, image.size.height / max(image.size.width, 1)))
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        } else {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.cortexPanel)
                .frame(width: maxWidth, height: 120)
                .overlay(Image(systemName: "photo").foregroundStyle(Color.cortexText.opacity(0.4)))
        }
    }
}

struct AnimatedImage: View {
    let data: Data
    @State private var image: UIImage?

    var body: some View {
        ZStack {
            if let image {
                AnimatedImageRepresentable(image: image)
            }
        }
        .task(id: data) {
            // 12.0.2 PERF: a GIF-kockák dekódolása háttérszálon fut — korábban
            // a makeUIView a főszálon dekódolt, és a profilra lépéskor
            // érezhetően befagyott az app (egy iPhone 15-nek ez nem fér bele).
            let decoded = await Task.detached(priority: .userInitiated) { [data] in
                UIImage.animatedImage(withGIFData: data) ?? UIImage(data: data)
            }.value
            if !Task.isCancelled { image = decoded }
        }
    }
}

private struct AnimatedImageRepresentable: UIViewRepresentable {
    let image: UIImage
    func makeUIView(context: Context) -> UIImageView {
        let view = UIImageView()
        view.contentMode = .scaleAspectFill
        view.clipsToBounds = true
        view.image = image
        return view
    }
    func updateUIView(_ uiView: UIImageView, context: Context) {
        if uiView.image !== image { uiView.image = image }
    }
    // 11.0.1 fix marad: a javasolt méretet adjuk vissza, sosem az intrinsic GIF-méretet.
    func sizeThatFits(_ proposal: ProposedViewSize, _ uiView: UIImageView, _ context: Context) -> CGSize {
        let intrinsic = uiView.intrinsicContentSize
        var width = proposal.width ?? intrinsic.width
        var height = proposal.height ?? intrinsic.height
        if !width.isFinite { width = intrinsic.width }
        if !height.isFinite { height = intrinsic.height }
        return CGSize(width: width, height: height)
    }
}

extension UIImage {
    /// Frame-by-frame decode of an animated GIF into a single animated UIImage.
    static func animatedImage(withGIFData data: Data, maxFrames: Int = 90) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let count = CGImageSourceGetCount(source)
        guard count > 1 else { return nil }
        // 12.0.2 PERF: hosszú GIF-eknél mintavételezünk (max ~90 kocka) —
        // a teljes kockasor dekódolása + memóriája volt a befagyás oka.
        let step = max(1, count / max(1, maxFrames))
        var frames: [UIImage] = []
        var duration: Double = 0
        for index in stride(from: 0, to: count, by: step) {
            guard let frame = CGImageSourceCreateImageAtIndex(source, index, nil) else { continue }
            frames.append(UIImage(cgImage: frame))
            let properties = CGImageSourceCopyPropertiesAtIndex(source, index, nil) as? [CFString: Any]
            let gif = properties?[kCGImagePropertyGIFDictionary] as? [CFString: Any]
            let delay = (gif?[kCGImagePropertyGIFUnclampedDelayTime] as? Double)
                ?? (gif?[kCGImagePropertyGIFDelayTime] as? Double) ?? 0.1
            duration += max(0.02, delay) * Double(step)
        }
        guard frames.count > 1 else { return nil }
        return UIImage.animatedImage(with: frames, duration: duration)
    }
}

// MARK: - Messages (conversation list)

struct NativeMessages: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    var initialUsername = ""
    @EnvironmentObject private var api: APIClient
    @State private var threads: [ChatThread] = []
    @State private var loading = true
    @State private var error: String?
    @State private var composing = false
    // 4.1.0: csoport-létrehozás a szál-listáról.
    @State private var newGroup = false
    // 4.1.3: fókusz-mód chat (fullScreenCover) + deep-link auto-present.
    @State private var openChat: ChatTarget?
    @State private var linkConsumed = false

    var body: some View {
        Group {
            if !initialUsername.isEmpty && !linkConsumed {
                // 4.1.3: deep-link chat → fókusz-mód cover (auto-present; bezárás után szál-lista).
                Color.clear
                    .onAppear {
                        if openChat == nil {
                            openChat = ChatTarget.dm(initialUsername)
                            linkConsumed = true
                        }
                    }
            } else if !api.signedIn {
                if api.hasStoredSession, !api.sessionValidated {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    NativeEmpty(title: "Sign in to send messages",
                                detail: "Messages are private and only visible to you and the other person.",
                                icon: "bubble.left.and.bubble.right")
                }
            } else {
                list
            }
        }
        .background(Color.cortexBlack)
        .navigationTitle(initialUsername.isEmpty ? "Messages" : initialUsername)
        .navigationBarTitleDisplayMode(initialUsername.isEmpty ? .large : .inline)
        .toolbar {
            if initialUsername.isEmpty && api.signedIn {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { newGroup = true } label: { Image(systemName: "person.3") }
                        .accessibilityLabel("New group")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { composing = true } label: { Image(systemName: "square.and.pencil") }
                        .accessibilityLabel("New message")
                }
            }
        }
        .sheet(isPresented: $composing) {
            NavigationStack { NewChatSheet { composing = false } }
        }
        .sheet(isPresented: $newGroup) {
            NavigationStack { GroupCreateSheet { Task { await load() } } }
        }
        .fullScreenCover(item: $openChat) { chatCoverView($0) }
        .task {
            // 4.1.3: deep-link módban is betöltjük a szál-listát — a bezárt chat után erre érkezik a user.
            // A munkamenet-érvényesítés aszinkron: megvárjuk, mielőtt üresnek
            // jelentenénk ki a listát. Addig pörgünk, amíg nincs döntés.
            while !Task.isCancelled {
                if await api.ensureSession() {
                    await load()
                } else if api.sessionValidated {
                    loading = false
                    return
                }
                do { try await Task.sleep(for: .seconds(8)) } catch { return }
            }
        }
    }

    private var list: some View {
        List {
            if let error {
                Section { ErrorNotice(text: error) }
            }
            if threads.isEmpty && !loading {
                NativeEmpty(title: "No conversations yet",
                            detail: "Open a friend from the list, or start a new message.",
                            icon: "bubble.left.and.bubble.right")
                    .listRowBackground(Color.clear)
            }
            let dms = threads.filter { !$0.isGroup }
            let groups = threads.filter { $0.isGroup }
            if !dms.isEmpty {
                Section { ForEach(dms) { thread in threadLink(thread) } } header: { Text("Direct") }
            }
            if !groups.isEmpty {
                Section { ForEach(groups) { thread in threadLink(thread) } } header: { Text("Groups") }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.cortexBlack)
        .refreshable { await load() }
    }

    @ViewBuilder private func threadLink(_ thread: ChatThread) -> some View {
        // 4.1.3: fókusz-mód — fullScreenCover a NavigationStack-push helyett (a tab-sáv nem fedheti be a composert).
        Button { openChat = thread.isGroup ? ChatTarget.grp(thread) : ChatTarget.dm(thread.username) } label: { row(thread) }
            .buttonStyle(.plain)
    }

    private func row(_ thread: ChatThread) -> some View {
        HStack(spacing: 12) {
            NativeAvatar(raw: thread.avatar).frame(width: 46, height: 46)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(thread.display).font(.subheadline.bold()).lineLimit(1)
                    if thread.isGroup {
                        Text("GROUP").font(.system(size: 8, weight: .black))
                            .foregroundStyle(Color.cortexPurple)
                            .padding(.horizontal, 5).padding(.vertical, 2)
                            .background(Color.cortexPurple.opacity(0.16), in: Capsule())
                    }
                    Spacer()
                    if let at = thread.lastAt {
                        Text(relative(at)).font(.caption2).foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 6) {
                    Text((thread.mine ? "You: " : "") + thread.last)
                        .font(.caption)
                        .foregroundStyle(thread.unread > 0 ? .primary : .secondary)
                        .lineLimit(1)
                    Spacer()
                    if thread.unread > 0 {
                        Text("\(thread.unread)")
                            .font(.system(size: 10, weight: .black))
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(Color.cortexPurple, in: Capsule())
                            .foregroundStyle(Color.cortexText)
                    }
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func load() async {
        do {
            let r = try await api.json("/api/messages/threads")
            threads = (r["threads"] as? [[String: Any]] ?? []).compactMap(ChatThread.init)
            error = nil
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
        loading = false
    }
}

private func relative(_ date: Date) -> String {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .abbreviated
    return formatter.localizedString(for: date, relativeTo: Date())
}

// MARK: - New chat

struct NewChatSheet: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var api: APIClient
    @Environment(\.dismiss) private var dismiss
    var onClose: () -> Void = {}
    @State private var friends: [SocialUser] = []
    @State private var search = ""
    @State private var found: [SocialUser] = []
    @State private var error: String?
    // 4.1.3: fókusz-mód chat a választás után.
    @State private var newChatTarget: ChatTarget?

    private var people: [SocialUser] {
        guard !search.trimmingCharacters(in: .whitespaces).isEmpty else { return friends }
        return found
    }

    var body: some View {
        List {
            Section("To") {
                TextField("Search a username", text: $search)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                ForEach(people) { person in
                    Button {
                        newChatTarget = ChatTarget.dm(person.name)
                    } label: {
                        HStack(spacing: 10) {
                            NativeAvatar(raw: person.avatar).frame(width: 36, height: 36)
                            Text(person.name).font(.subheadline.bold())
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            Section("Friends") {
                ForEach(friends) { person in
                    Button {
                        newChatTarget = ChatTarget.dm(person.name)
                    } label: {
                        HStack(spacing: 10) {
                            NativeAvatar(raw: person.avatar).frame(width: 36, height: 36)
                            Text(person.name).font(.subheadline.bold())
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            if let error { Section { ErrorNotice(text: error) } }
        }
        .navigationTitle("New message")
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { onClose(); dismiss() } } }
        .fullScreenCover(item: $newChatTarget) { chatCoverView($0) }
        .task { await loadFriends() }
        .onChange(of: search) { _, value in
            guard value.trimmingCharacters(in: .whitespaces).count >= 2 else { found = []; return }
            Task { await searchPeople(value) }
        }
    }

    private func loadFriends() async {
        guard await api.ensureSession() else { return }
        do {
            let r = try await api.json("/api/friends")
            friends = (r["friends"] as? [[String: Any]] ?? []).compactMap(SocialUser.init)
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private func searchPeople(_ text: String) async {
        do {
            let r = try await api.json("/api/user/search", query: ["q": text])
            found = (r["users"] as? [[String: Any]] ?? []).compactMap(SocialUser.init)
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }
}

// MARK: - One conversation

struct ChatThreadView: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let username: String
    @EnvironmentObject private var api: APIClient
    @State private var messages: [ChatMessage] = []
    @State private var draft = ""
    @State private var error: String?
    @State private var loading = true
    @State private var picked: PhotosPickerItem?
    @State private var attaching = false
    /// 7.3: keresés a beszélgetésben + idézetes válasz.
    @State private var search = ""
    @State private var replyTo: ChatMessage?
    /// Megosztások: epizód, party-meghívó. (4.0.0: a hívás a CallEngine-en fut.)
    @State private var sharingEpisode = false
    @State private var invitingParty = false
    // 4.1.0: beépített GIF-választó + teljes képnézegető.
    @State private var gifs = false
    @State private var viewer: ViewerItem?
    // 4.1.1: lazy képbetöltés (a szerver csak az utolsó ~15 payloadot küldi).
    @State private var loadingImages: Set<Int> = []
    @State private var loadedImages: [Int: String] = [:]
    // 4.1.3: kereső-toggle a fókusz-mód fejlécben (a .searchable nav-bar nem létezik cover-ben).
    @State private var searchOpen = false
    @FocusState private var composerFocused: Bool
    // 4.2.0: hangüzenet-felvétel, küldés-állapot, görgetés-a-legaljára.
    @StateObject private var voiceRecorder = VoiceNoteRecorder()
    @State private var sending = false
    @State private var awayFromBottom = false
    // 6.0.0: csoport-hívás választó a fókusz-mód fejléc person.3 ikonjából.
    @State private var groupSheet = false

    private var rows: [ChatRow] {
        ChatRow.build(search.isEmpty ? messages : messages.filter {
            $0.text.localizedCaseInsensitiveContains(search)
        })
    }
    private var canSend: Bool {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return !text.isEmpty && text.count <= 2000
    }

    var body: some View {
        VStack(spacing: 0) {
        // 4.1.3: fókusz-mód fejléc (bezárás + verzió + hívás + kereső).
        ChatFocusHeader(title: username,
                        onCall: { CallEngine.shared.startOutgoing(name: username, video: false) },
                        onMembers: { groupSheet = true },
                        onSearch: { searchOpen.toggle() })
                        .sheet(isPresented: $groupSheet) { GroupCallSheet(preselected: username) }
        if searchOpen {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").font(.system(size: 12, weight: .bold)).foregroundStyle(.secondary)
                TextField("Search messages", text: $search)
                    .font(.subheadline)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                if !search.isEmpty {
                    Button { search = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                        .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            .background(Color.cortexPanel)
        }
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 10) {
                    if loading && messages.isEmpty {
                        ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                    }
                    if messages.isEmpty && !loading {
                        Text("Say hi — this is the start of the conversation.")
                            .font(.subheadline).foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity).padding(.top, 40)
                    }
                    ForEach(rows) { row in
                        switch row {
                        case .day(let date):
                            dayHeader(date)
                        case .message(let message):
                            bubble(message).id(message.id)
                        }
                    }
                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 16)
            }
            .scrollDismissesKeyboard(.interactively)
            .onChange(of: messages.count) { _, _ in
                withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo("bottom", anchor: .bottom) }
            }
            .onChange(of: composerFocused) { _, focused in
                if focused { withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo("bottom", anchor: .bottom) } }
            }
            .onScrollGeometryChange(for: Bool.self) { g in
                let maxOffset = g.contentSize.height + g.contentInsets.bottom - g.containerSize.height
                return maxOffset - g.contentOffset.y > 80
            } action: { _, away in awayFromBottom = away }
            .onAppear { proxy.scrollTo("bottom", anchor: .bottom) }
            .overlay(alignment: .bottomTrailing) {
                if awayFromBottom {
                    Button { withAnimation(.easeOut(duration: 0.2)) { proxy.scrollTo("bottom", anchor: .bottom) } } label: {
                        Image(systemName: "chevron.down").font(.system(size: 14, weight: .bold))
                            .foregroundStyle(Color.cortexText).frame(width: 36, height: 36)
                            .background(.ultraThinMaterial, in: Circle())
                    }
                    .accessibilityLabel("Scroll to latest")
                    .padding(.trailing, 12).padding(.bottom, 10)
                    .transition(.opacity.combined(with: .scale(scale: 0.8)))
                }
            }
            .animation(.easeOut(duration: 0.15), value: awayFromBottom)
        }
        composer
        }
        .background(Color.cortexBlack)
        .sheet(isPresented: $sharingEpisode) {
            EpisodeSharePicker { anime in
                sendRaw("@ep:\(anime.id)/1#\(anime.title)")
            }
        }
        .sheet(isPresented: $invitingParty) {
            PartyInviteSheet { code in sendRaw("@party:\(code)") }
        }
        .sheet(isPresented: $gifs) {
            GifPickerSheet { payload in Task { await sendImagePayload(payload) } }
        }
        .sheet(item: $viewer) { item in
            ImageViewerSheet(image: item.image)
        }
        .task(id: username) {
            await load(markRead: true)
            loading = false
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(4)) } catch { return }
                await load(markRead: true)
            }
        }
    }

    private func dayHeader(_ date: Date) -> some View {
        Text(dayTitle(date))
            .font(.system(size: 10, weight: .black)).tracking(1.2)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
    }

    @ViewBuilder private func bubble(_ message: ChatMessage) -> some View {
        HStack(alignment: .bottom, spacing: 6) {
            if message.mine { Spacer(minLength: 50) }
            VStack(alignment: message.mine ? .trailing : .leading, spacing: 3) {
                if let card = ShareCard.parse(message.text) {
                    ShareCardView(card: card, mine: message.mine)
                } else if message.isVoice, let audio = message.image {
                    VoiceNoteBubble(dataURL: audio)
                } else if message.imageRemote {
                    lazyImage(message)
                } else if let image = message.image, !image.isEmpty {
                    ChatImage(dataURL: image)
                        .overlay(alignment: .bottomTrailing) {
                            if message.isGIF {
                                Text("GIF").font(.system(size: 8, weight: .black))
                                    .padding(.horizontal, 5).padding(.vertical, 2)
                                    .background(.black.opacity(0.55), in: Capsule())
                                    .padding(6)
                            }
                        }
                        .contextMenu {
                            Button { UIPasteboard.general.image = UIImage(data: image.split(separator: ",").last.flatMap { Data(base64Encoded: String($0)) } ?? Data()) } label: {
                                Label("Copy image", systemImage: "doc.on.doc")
                            }
                            if message.mine && message.id > 0 {
                                Button(role: .destructive) { Task { await delete(message) } } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                        .onTapGesture { viewer = ViewerItem(image: image) }
                }
                if !message.text.isEmpty {
                    // 7.3: a "> " sorral kezdődő üzenet első sora idézet.
                    let parts = message.text.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
                    let quote = message.text.hasPrefix("> ") ? String(parts[0].dropFirst(2)) : nil
                    let rest = quote == nil ? message.text : (parts.count > 1 ? String(parts[1]) : "")
                    VStack(alignment: .leading, spacing: 5) {
                        if let quote, !quote.isEmpty {
                            HStack(spacing: 6) {
                                RoundedRectangle(cornerRadius: 2).fill(Color.cortexPurple).frame(width: 3)
                                Text(quote).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                Spacer(minLength: 0)
                            }
                            .padding(6)
                            .background(.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                        }
                        if !rest.isEmpty {
                            chatLinked(rest).font(.subheadline).foregroundStyle(Color.cortexText).tint(Color.cortexPurple)
                        }
                    }
                    .padding(.horizontal, 13).padding(.vertical, 9)
                    .background(message.mine ? Color.cortexPurple.opacity(0.30) : Color.cortexPanel,
                                in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .contextMenu {
                        Button { replyTo = message } label: { Label("Reply", systemImage: "arrowshape.turn.up.left") }
                        Button { UIPasteboard.general.string = message.text } label: { Label("Copy", systemImage: "doc.on.doc") }
                        if message.mine && message.id > 0 {
                            Button(role: .destructive) { Task { await delete(message) } } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    .modifier(HeartBurst())
                    .gesture(
                        DragGesture(minimumDistance: 24)
                            .onEnded { value in
                                // Jobbra húzás = válasz (a függőleges görgetést nem bántjuk).
                                if value.translation.width > 60,
                                   abs(value.translation.width) > abs(value.translation.height) {
                                    replyTo = message
                                }
                            }
                    )
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(message.mine ? Color.cortexPurple.opacity(0.35) : .white.opacity(0.06), lineWidth: 1))
                        .contextMenu {
                        Button {
                            UIPasteboard.general.string = message.text
                        } label: { Label("Copy", systemImage: "doc.on.doc") }
                            if message.mine && message.id > 0 {
                                Button(role: .destructive) { Task { await delete(message) } } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                        }
                }
                if message.mine {
                    switch message.delivery {
                    case .sending: Text("Sending…").font(.system(size: 9)).foregroundStyle(.secondary)
                    case .failed:
                        Button { Task { await retry(message) } } label: {
                            Text("Not delivered · tap to retry").font(.system(size: 9, weight: .bold)).foregroundStyle(.orange)
                        }
                        .buttonStyle(.plain)
                    case .sent:
                        if let at = message.at {
                            Text(at.formatted(date: .omitted, time: .shortened))
                                .font(.system(size: 9)).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            if !message.mine { Spacer(minLength: 50) }
        }
    }

    private var composer: some View {
        VStack(spacing: 0) {
            if let replyTo {
                HStack(spacing: 8) {
                    RoundedRectangle(cornerRadius: 2).fill(Color.cortexPurple).frame(width: 3)
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Replying").font(.system(size: 9, weight: .black)).foregroundStyle(Color.cortexPurple)
                        Text(replyTo.text).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Button { self.replyTo = nil } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary)
                    }
                    .accessibilityLabel("Cancel reply")
                }
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(.white.opacity(0.05))
            }
            if let error {
                Text(error).font(.caption2).foregroundStyle(.orange)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 14).padding(.top, 6)
            }
            if attaching {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(.white)
                    Text("Preparing the image…").font(.caption2).foregroundStyle(.secondary)
                    Spacer()
                }
                .padding(.horizontal, 14).padding(.top, 6)
            }
            if voiceRecorder.recording || voiceRecorder.finished {
                VoiceRecordBar(recorder: voiceRecorder) { payload in Task { await sendVoice(payload) } }
            } else {
            HStack(alignment: .bottom, spacing: 8) {
                Menu {
                    Button { voiceRecorder.start() } label: { Label("Record voice message", systemImage: "mic.fill") }
                    Button { sharingEpisode = true } label: { Label("Share an episode", systemImage: "play.rectangle") }
                    Button { invitingParty = true } label: { Label("Invite to watch party", systemImage: "person.3") }
                    Button { CallEngine.shared.startOutgoing(name: username, video: false) } label: { Label("Voice call", systemImage: "phone") }
                    Button { CallEngine.shared.startOutgoing(name: username, video: true) } label: { Label("Video call", systemImage: "video") }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.cortexPurple)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .accessibilityLabel("Share or call")
                Button { gifs = true } label: {
                    Text("GIF").font(.system(size: 12, weight: .black))
                        .foregroundStyle(Color.cortexPurple)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .disabled(!api.signedIn)
                .accessibilityLabel("Send a GIF")
                PhotosPicker(selection: $picked, matching: .images, photoLibrary: .shared()) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 19, weight: .semibold))
                        .foregroundStyle(Color.cortexPurple)
                        .frame(width: 42, height: 42)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .disabled(!api.signedIn)
                .accessibilityLabel("Send a photo or GIF")
                TextField("Message", text: $draft, axis: .vertical)
                    .lineLimit(1...5)
                    .focused($composerFocused)
                    .padding(.horizontal, 12).padding(.vertical, 9)
                    .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                Button {
                    Task { await send() }
                } label: {
                    if sending {
                        ProgressView().controlSize(.regular).tint(Color.cortexPurple)
                            .frame(width: 44, height: 44)
                    } else {
                        Image(systemName: "arrow.up.circle.fill")
                            .font(.system(size: 30))
                            .foregroundStyle(canSend ? Color.cortexPurple : Color.white.opacity(0.25))
                            .frame(width: 44, height: 44)
                    }
                }
                .accessibilityLabel("Send message")
                .disabled(!canSend || !api.signedIn || sending)
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
            }
            if draft.count > 1600 {
                Text("\(draft.count)/2000").font(.system(size: 9)).foregroundStyle(draft.count > 2000 ? .orange : .secondary)
                    .frame(maxWidth: .infinity, alignment: .trailing).padding(.trailing, 16).padding(.bottom, 4)
            }
        }
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.08)).frame(height: 1) }
        .onChange(of: picked) { _, item in
            Task {
                await sendImage(item)
                picked = nil
            }
        }
    }

    private func dayTitle(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "TODAY" }
        if calendar.isDateInYesterday(date) { return "YESTERDAY" }
        return date.formatted(.dateTime.weekday(.wide).day().month(.wide)).uppercased()
    }

    private func load(markRead: Bool) async {
        guard await api.ensureSession() else { return }
        do {
            let r = try await api.json("/api/messages", query: ["with": username])
            let fresh = (r["messages"] as? [[String: Any]] ?? []).compactMap { row -> ChatMessage? in
                guard var m = ChatMessage(row) else { return nil }
                if m.image == nil, let cached = loadedImages[m.id] { m.image = cached }
                return m
            }
            // Keep a pending bubble alive until the server answers; otherwise it flickers away.
            let pending = messages.filter { $0.id < 0 }
            messages = fresh + pending
            error = nil
            if markRead {
                _ = try? await api.json("/api/messages/read", method: "POST", body: ["with": username])
            }
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    /// Nyers üzenet küldése (megosztott kártyák, meghívók) — nem rak függő buborékot.
    private func sendRaw(_ text: String) {
        Task {
            _ = try? await api.json("/api/messages", method: "POST", body: ["to": username, "body": text])
            await load(markRead: true)
        }
    }

    private func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 2000, !sending else { return }
        sending = true
        defer { sending = false }
        draft = ""
        // 7.3: idézetes válasz — az első sor "> idézet", a szerver tárolja így.
        var outgoing = text
        if let replyTo {
            let quoted = String(replyTo.text.prefix(80)).replacingOccurrences(of: "\n", with: " ")
            outgoing = "> " + quoted + "\n" + text
            self.replyTo = nil
        }
        let pending = ChatMessage(pending: outgoing)
        messages.append(pending)
        do {
            _ = try await api.json("/api/messages", method: "POST", body: ["to": username, "body": outgoing])
            messages.removeAll { $0.id == pending.id }
            await load(markRead: true)
        } catch {
            if let index = messages.firstIndex(where: { $0.id == pending.id }) {
                messages[index].delivery = .failed
            }
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private func retry(_ message: ChatMessage) async {
        guard message.id < 0 else { return }
        messages.removeAll { $0.id == message.id }
        draft = message.text
        await send()
    }

    private func sendImage(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        attaching = true
        defer { attaching = false }
        guard let data = try? await item.loadTransferable(type: Data.self) else {
            error = "That file could not be read."
            return
        }
        guard let payload = ChatAttachment.prepare(data) else {
            error = "That image is too large — pick a smaller photo or a GIF under 250 KB."
            return
        }
        let pending = ChatMessage(pending: "", image: payload)
        messages.append(pending)
        do {
            _ = try await api.json("/api/messages", method: "POST", body: ["to": username, "image": payload])
            messages.removeAll { $0.id == pending.id }
            await load(markRead: true)
        } catch {
            if let index = messages.firstIndex(where: { $0.id == pending.id }) {
                messages[index].delivery = .failed
            }
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    // 4.2.0: automatikus betöltés megjelenéskor (nem kell rákoppintani); hangnál wave-placeholder.
    private func lazyImage(_ message: ChatMessage) -> some View {
        RoundedRectangle(cornerRadius: 14, style: .continuous)
            .fill(Color.cortexPanel)
            .frame(width: 190, height: message.isVoice ? 64 : 130)
            .overlay(
                VStack(spacing: 6) {
                    if loadingImages.contains(message.id) {
                        ProgressView().tint(.white)
                    } else {
                        Image(systemName: message.isVoice ? "waveform" : "photo").font(.system(size: 26, weight: .semibold))
                        Text(message.isVoice ? "Voice message" : "Loading…").font(.system(size: 10, weight: .black))
                    }
                }
                .foregroundStyle(Color.cortexText.opacity(0.65))
            )
            .overlay(alignment: .bottomTrailing) {
                if message.isGIF {
                    Text("GIF").font(.system(size: 8, weight: .black))
                        .padding(.horizontal, 5).padding(.vertical, 2)
                        .background(.black.opacity(0.55), in: Capsule())
                        .padding(6)
                }
            }
            .task(id: message.id) { await loadRemoteImage(message) }
    }

    private func loadRemoteImage(_ message: ChatMessage) async {
        guard message.image == nil, message.imageRemote, !loadingImages.contains(message.id), await api.ensureSession() else { return }
        loadingImages.insert(message.id)
        defer { loadingImages.remove(message.id) }
        do {
            let r = try await api.json("/api/messages/image", query: ["id": String(message.id)])
            if let data = r["data"] as? String {
                loadedImages[message.id] = data
                if let index = messages.firstIndex(where: { $0.id == message.id }) {
                    messages[index].image = data
                    messages[index].imageRemote = false
                }
            }
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    // 4.1.0: GIF-választóból érkező payload (tenor-URL → resolve → data URI) küldése DM-ben.
    private func sendImagePayload(_ raw: String) async {
        attaching = true
        defer { attaching = false }
        let payload = await gifResolvedPayload(raw, api: api)
        let pending = ChatMessage(pending: "", image: payload)
        messages.append(pending)
        do {
            _ = try await api.json("/api/messages", method: "POST", body: ["to": username, "image": payload])
            messages.removeAll { $0.id == pending.id }
            await load(markRead: true)
        } catch {
            messages.removeAll { $0.id == pending.id }
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    // 4.2.0: hangüzenet küldése (data:audio/mp4 data URI — a worker pontosan ezt várja).
    private func sendVoice(_ payload: String) async {
        let pending = ChatMessage(pending: "", image: payload)
        messages.append(pending)
        do {
            _ = try await api.json("/api/messages", method: "POST", body: ["to": username, "image": payload])
            messages.removeAll { $0.id == pending.id }
            await load(markRead: true)
        } catch {
            if let index = messages.firstIndex(where: { $0.id == pending.id }) {
                messages[index].delivery = .failed
            }
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    // 4.1.2: a szövegbuborékban az URL-ek kattinthatók.
    private func chatLinked(_ raw: String) -> Text {
        var attr = AttributedString(raw)
        if let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) {
            let ns = raw as NSString
            for m in detector.matches(in: raw, options: [], range: NSRange(location: 0, length: ns.length)) {
                if let url = m.url, let r = Range(m.range, in: raw),
                   let lo = AttributedString.Index(r.lowerBound, within: attr),
                   let hi = AttributedString.Index(r.upperBound, within: attr) {
                    attr[lo..<hi].link = url
                }
            }
        }
        return Text(attr)
    }

    private func delete(_ message: ChatMessage) async {
        do {
            _ = try await api.json("/api/messages/\(message.id)", method: "DELETE")
            messages.removeAll { $0.id == message.id }
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }
}

enum ChatRow: Identifiable {
    case day(Date)
    case message(ChatMessage)

    var id: String {
        switch self {
        case .day(let date): return "day-\(date.timeIntervalSince1970)"
        case .message(let message): return "m-\(message.id)"
        }
    }

    static func build(_ messages: [ChatMessage]) -> [ChatRow] {
        var out: [ChatRow] = []
        var last: Date?
        for message in messages {
            let day = Calendar.current.startOfDay(for: message.at ?? Date())
            if last != day { out.append(.day(day)); last = day }
            out.append(.message(message))
        }
        return out
    }
}

// MARK: - Public profile

struct NativePublicProfile: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let id: Int
    @EnvironmentObject private var api: APIClient
    @State private var user: NativeUser?
    @State private var watchlist: [Anime] = []
    @State private var activity: [String] = []
    @State private var friendStatus = "none"
    @State private var count = 0
    @State private var error: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let user {
                    ProfileCard(name: user.username,
                                avatar: user.avatar,
                                banner: user.banner,
                                status: user.status,
                                bio: user.bio,
                                decoration: user.decoration ?? "none",
                                accent: ProfileAccent.color(user.accent),
                                friends: count,
                                dcDecoration: user.dcDecoration)
                    if api.signedIn && api.user?.id != id {
                        HStack(spacing: 10) {
                            Button(friendLabel) { Task { await add() } }
                                .buttonStyle(.bordered)
                                .disabled(["friends", "sent"].contains(friendStatus))
                                .frame(minHeight: 44)
                            NavigationLink { NativeMessages(initialUsername: user.username) } label: {
                                Label("Message", systemImage: "bubble.left.fill")
                                    .frame(minHeight: 44)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    }
                    if !watchlist.isEmpty { AnimeShelf(title: "Watchlist", items: watchlist) }
                    if !activity.isEmpty {
                        SectionHeading(title: "Recent activity")
                        ForEach(Array(activity.enumerated()), id: \.offset) { _, text in
                            Text(text).font(.caption).padding(12)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }
                } else if error == nil {
                    ProgressView("Loading profile…").frame(maxWidth: .infinity).padding(.top, 40)
                }
                if let error { NativeError(text: error) { Task { await load() } } }
            }
            .padding(16)
        }
        .background(Color.cortexBlack)
        .navigationTitle(user?.username ?? "Profile")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
    }

    private var friendLabel: String {
        switch friendStatus {
        case "incoming": return "Accept request"
        case "friends": return "Friends"
        case "sent": return "Request sent"
        default: return "Add friend"
        }
    }

    private func load() async {
        do {
            let r = try await api.json("/api/user/\(id)")
            user = (r["user"] as? [String: Any]).flatMap(NativeUser.init)
            watchlist = (r["watchlist"] as? [[String: Any]] ?? []).compactMap(watchlistAnime)
            activity = (r["activity"] as? [[String: Any]] ?? []).map {
                "\($0["title"] as? String ?? "Anime") · Episode \($0["episode"] as? Int ?? 1)"
            }
            friendStatus = r["friendStatus"] as? String ?? "none"
            let stats = try await api.json("/api/user/stats", query: ["id": String(id)])
            count = stats["friends"] as? Int ?? 0
            error = nil
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private func add() async {
        do {
            if friendStatus == "incoming" {
                _ = try await api.json("/api/friends/accept", method: "POST", body: ["requesterId": id])
            } else {
                _ = try await api.json("/api/friends/request", method: "POST", body: ["username": user?.username ?? ""])
            }
            await load()
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }
}

/// Turns a picked photo (or an animated GIF) into the data URL the worker accepts: 380 000
/// characters maximum, png / jpeg / webp / gif.
enum ChatAttachment {
    static let limit = 380_000

    static func prepare(_ data: Data) -> String? {
        let isGIF = data.count > 6 && (data.prefix(6) == Data("GIF87a".utf8) || data.prefix(6) == Data("GIF89a".utf8))
        if isGIF {
            let payload = "data:image/gif;base64," + data.base64EncodedString()
            return payload.count <= limit ? payload : nil
        }
        guard let image = UIImage(data: data) else { return nil }
        var quality: CGFloat = 0.75
        var maxSide: CGFloat = 1200
        while maxSide >= 400 {
            let scale = min(1, maxSide / max(image.size.width, image.size.height, 1))
            let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
            let renderer = UIGraphicsImageRenderer(size: size)
            let shrunk = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
            if let jpeg = shrunk.jpegData(compressionQuality: quality) {
                let payload = "data:image/jpeg;base64," + jpeg.base64EncodedString()
                if payload.count <= limit { return payload }
            }
            quality = max(0.35, quality - 0.15)
            if quality <= 0.35 { maxSide *= 0.75; quality = 0.6 }
        }
        return nil
    }
}


// MARK: - Unread badge (7.3)

/// Olvasatlan üzenetek száma a Profil Messages során. A saját hálózati hívását
/// csinálja, hogy a Profilt ne kelljen tehermentesíteni; a munkamenetet megvárja.
struct MessagesUnreadBadge: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var api: APIClient
    @State private var count = 0

    var body: some View {
        Group {
            if count > 0 {
                Text("\(count)")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(Color.cortexText)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Color.cortexPurple, in: Capsule())
            }
        }
        .task {
            guard await api.ensureSession() else { return }
            guard let row = try? await api.json("/api/messages/threads"),
                  let threads = row["threads"] as? [[String: Any]] else { return }
            count = threads.compactMap { $0["unread"] as? Int }.reduce(0, +)
        }
        .accessibilityLabel(count > 0 ? "\(count) unread messages" : "No unread messages")
    }
}


/// Barátkérések száma a Profil Friends során (7.3/2.0 mintára).
struct FriendRequestBadge: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var api: APIClient
    @State private var count = 0

    var body: some View {
        Group {
            if count > 0 {
                Text("\(count)")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(Color.cortexText)
                    .padding(.horizontal, 7).padding(.vertical, 2)
                    .background(Color.cortexPurple, in: Capsule())
            }
        }
        .task {
            guard await api.ensureSession() else { return }
            guard let row = try? await api.json("/api/friends/requests"),
                  let reqs = row["requests"] as? [[String: Any]] else { return }
            count = reqs.count
        }
        .accessibilityLabel(count > 0 ? "\(count) friend requests" : "No friend requests")
    }
}

/// Dupla koppintásra szív-kitörés az üzeneten (helyi visszajelzés, nem küld semmit).
struct HeartBurst: ViewModifier {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @State private var burst = false

    func body(content: Content) -> some View {
        content
            .overlay {
                if burst {
                    Image(systemName: "heart.fill")
                        .font(.system(size: 54))
                        .foregroundStyle(Color.cortexPurple)
                        .shadow(color: Color.cortexPurple.opacity(0.7), radius: 12)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .onTapGesture(count: 2) {
                withAnimation(.spring(response: 0.22, dampingFraction: 0.55)) { burst = true }
                #if canImport(UIKit)
                UIImpactFeedbackGenerator(style: .light).impactOccurred()
                #endif
                Task {
                    try? await Task.sleep(for: .seconds(0.65))
                    withAnimation(.easeOut(duration: 0.25)) { burst = false }
                }
            }
    }
}

/// 6.0.0: csoport-hívás indító — barátok többszörös kijelölésével (a chat-partner előre kijelölve).
struct GroupCallSheet: View {
    @Environment(\.dismiss) private var dismiss
    let preselected: String
    @State private var names: [String] = []
    @State private var selected: Set<String> = []
    @State private var loading = true
    @State private var loadError = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if loading {
                    Spacer(); ProgressView(); Spacer()
                } else if !loadError.isEmpty {
                    Spacer(); Text(loadError).font(.footnote).foregroundStyle(.secondary); Spacer()
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(names, id: \.self) { name in
                                Button { toggle(name) } label: {
                                    HStack {
                                        Text(name).font(.subheadline.bold()).foregroundStyle(Color.cortexText)
                                        Spacer()
                                        Image(systemName: selected.contains(name) ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(selected.contains(name) ? Color.cortexPurple : Color.secondary)
                                    }
                                    .padding(12)
                                    .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                    Button {
                        CallEngine.shared.startGroupOutgoing(names: selected.sorted(), video: false)
                        dismiss()
                    } label: {
                        Text(AppLanguage.text(en: "Start group call (\(selected.count))", hu: "Csoport hívás indítása (\(selected.count))"))
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(12)
                            .background(selected.isEmpty ? Color.cortexPanel : Color.cortexPurple, in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(selected.isEmpty ? Color.secondary : Color.white)
                    }
                    .disabled(selected.isEmpty)
                    .padding(16)
                }
            }
            .navigationTitle(AppLanguage.text(en: "Group call", hu: "Csoport hívás"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(AppLanguage.text(en: "Close", hu: "Bezár")) { dismiss() } } }
        }
        .task { await load() }
    }

    private func toggle(_ name: String) {
        if selected.contains(name) { selected.remove(name) } else { selected.insert(name) }
    }

    private func load() async {
        do {
            let rows = try await APIClient.shared?.json("/api/friends") ?? [:]
            let list = rows["friends"] as? [[String: Any]] ?? []
            names = list.compactMap { $0["username"] as? String }
            selected = names.contains(preselected) ? [preselected] : []
            loading = false
        } catch {
            loadError = AppLanguage.text(en: "Friends could not be loaded.", hu: "A barátok nem tölthetőek be.")
            loading = false
        }
    }
}
