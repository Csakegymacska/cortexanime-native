//  MessengerKit.swift
//  4.1.0 — messenger 2.0 az appban: csoportok, beépített GIF-választó, kép-nézegető.
//  A dizájn-fagyasztott fájlok (CortexPalette, Appearance, PlayerControls, Decorations*,
//  BootAnimation, HomeView) érintetlenek — ez az új fájl csak meglévő, nyilvános
//  komponenseket használ (ChatImage, AnimatedImage, NativeAvatar, CortexPalette színek,
//  APIClient). A DM-kontraktus változatlan; a csoportok a /api/groups/* végpontot használják.

import SwiftUI
import PhotosUI
import UIKit

// MARK: - GIF-feloldás (a worker /api/gif/resolve data-URI-t ad ≤285 KB-ig, iOS-kompatibilis)

@MainActor
func gifResolvedPayload(_ raw: String, api: APIClient) async -> String {
    if raw.hasPrefix("data:") { return raw }
    guard raw.hasPrefix("https://media.tenor.com/") else { return raw }
    if let r = try? await api.json("/api/gif/resolve", query: ["u": raw]) {
        if let d = r["data"] as? String { return d }
        if (r["remote"] as? Bool) == true { return raw }
    }
    return raw
}

// MARK: - Kép-nézegető (teljes képernyő, pinch-zoom, másolás, megosztás)

struct ViewerItem: Identifiable {
    let id = UUID()
    let image: String
}

struct ImageViewerSheet: View {
    let image: String
    @Environment(\.dismiss) private var dismiss
    @State private var data: Data?
    @State private var scale: CGFloat = 1
    @State private var sharing = false
    @State private var note: String?

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                Spacer(minLength: 0)
                Group {
                    if let data {
                        if isGIF {
                            AnimatedImage(data: data)
                                .aspectRatio(contentMode: .fit)
                                .scaleEffect(scale)
                        } else if let ui = UIImage(data: data) {
                            Image(uiImage: ui)
                                .resizable().aspectRatio(contentMode: .fit)
                                .scaleEffect(scale)
                        } else {
                            ProgressView().tint(.white)
                        }
                    } else {
                        ProgressView().tint(.white)
                    }
                }
                .gesture(
                    MagnificationGesture()
                        .onChanged { scale = max(1, min(4, $0)) }
                        .onEnded { _ in withAnimation(.easeOut(duration: 0.2)) { scale = 1 } }
                )
                Spacer(minLength: 0)
                HStack(spacing: 10) {
                    viewerButton("doc.on.doc", "Copy") { copyImage() }
                    viewerButton("square.and.arrow.up", "Share") { sharing = true }
                    viewerButton("xmark", "Close") { dismiss() }
                }
                .padding(.bottom, 18)
            }
            if let note {
                Text(note).font(.caption).foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.black.opacity(0.6), in: Capsule())
                    .offset(y: -140)
            }
        }
        .task { await load() }
        .sheet(isPresented: $sharing) {
            if let data { ActivityView(items: [data]) }
        }
    }

    private var isGIF: Bool {
        image.hasPrefix("data:image/gif") || image.hasPrefix("https://media.tenor.com/")
    }

    private func viewerButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 17, weight: .semibold))
                Text(label).font(.system(size: 9, weight: .bold))
            }
            .foregroundStyle(.white)
            .frame(width: 64, height: 54)
            .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
    }

    private func load() async {
        if image.hasPrefix("data:") {
            guard let comma = image.firstIndex(of: ",") else { return }
            data = Data(base64Encoded: String(image[image.index(after: comma)...]))
        } else if let url = URL(string: image) {
            do {
                let (d, _) = try await URLSession.shared.data(from: url)
                data = d
            } catch {
                note = "Could not load the image."
            }
        }
    }

    private func copyImage() {
        guard let data else { return }
        if let ui = UIImage(data: data) {
            UIPasteboard.general.image = ui
        } else {
            UIPasteboard.general.setValue(data, forPasteboardType: "com.compuserve.gif")
        }
        note = "Copied"
        Task { try? await Task.sleep(for: .seconds(1.4)); note = nil }
    }
}

struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }
    func updateUIViewController(_ vc: UIActivityViewController, context: Context) {}
}

// MARK: - GIF-választó (beépített kereső — a worker tenor-kaparáás + fallback csomag)

struct GifPickerSheet: View {
    let onPick: (String) -> Void
    @EnvironmentObject private var api: APIClient
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var gifs: [(preview: String, full: String)] = []
    @State private var page = 1
    @State private var loading = false
    @State private var searched = false
    @State private var loadTask: Task<Void, Never>?

    private let columns = [GridItem(.adaptive(minimum: 104), spacing: 8)]

    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField("Search GIFs…", text: $query)
                        .textFieldStyle(.plain)
                    if !query.isEmpty {
                        Button { query = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
                    }
                }
                .padding(10)
                .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .padding(.horizontal, 14)

                if gifs.isEmpty && loading {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if gifs.isEmpty && searched {
                    VStack(spacing: 8) {
                        Image(systemName: "sparkles").font(.system(size: 28)).foregroundStyle(.secondary)
                        Text("No results — try another search.").font(.subheadline).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 8) {
                            ForEach(Array(gifs.enumerated()), id: \.offset) { _, gif in
                                Button {
                                    let full = gif.full
                                    dismiss()
                                    onPick(full)
                                } label: {
                                    AsyncImage(url: URL(string: gif.preview)) { phase in
                                        if let img = phase.image {
                                            img.resizable().scaledToFill()
                                        } else {
                                            Color.cortexPanel
                                        }
                                    }
                                    .frame(width: 104, height: 110)
                                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                }
                            }
                        }
                        .padding(.horizontal, 14)
                        if page < 9 && !gifs.isEmpty {
                            Button {
                                Task { await load(page: page + 1, reset: false) }
                            } label: {
                                if loading { ProgressView() } else { Text("Load more").font(.subheadline.bold()) }
                            }
                            .padding(.vertical, 12)
                        }
                    }
                }
            }
            .background(Color.cortexBlack)
            .navigationTitle("GIFs")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .onAppear { loadTask?.cancel(); loadTask = Task { await load(page: 1, reset: true) } }
        .onChange(of: query) { _, _ in
            loadTask?.cancel()
            loadTask = Task {
                try? await Task.sleep(for: .seconds(0.4))
                if !Task.isCancelled { await load(page: 1, reset: true) }
            }
        }
    }

    private func load(page newPage: Int, reset: Bool) async {
        guard !loading else { return }
        loading = true
        defer { loading = false }
        if reset { searched = false }
        do {
            let q = query.trimmingCharacters(in: .whitespaces)
            let r = try await api.json("/api/gif", query: ["q": q.isEmpty ? "trending anime" : q, "p": String(newPage)])
            let rows = (r["gifs"] as? [[String: Any]] ?? []).compactMap { row -> (String, String)? in
                guard let p = row["preview"] as? String, let f = row["full"] as? String else { return nil }
                return (p, f)
            }
            if reset { gifs = rows } else { gifs += rows }
            page = newPage
            searched = true
        } catch {
            if reset { gifs = []; searched = true }
        }
    }
}

// MARK: - Csoport létrehozása (barát-választó + név)

struct GroupCreateSheet: View {
    let onCreated: () -> Void
    @EnvironmentObject private var api: APIClient
    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var friends: [(name: String, avatar: String?)] = []
    @State private var picked: Set<String> = []
    @State private var loading = true
    @State private var creating = false
    @State private var error: String?

    var body: some View {
        NavigationStack {
            Group {
                if loading {
                    ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    Form {
                        Section("Group name") {
                            TextField("e.g. Anime Squad", text: $title)
                        }
                        Section("Add friends (\(picked.count) picked)") {
                            if friends.isEmpty {
                                Text("No friends yet — add friends first, then create a group.")
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                            ForEach(friends, id: \.name) { f in
                                Button {
                                    if picked.contains(f.name) { picked.remove(f.name) } else { picked.insert(f.name) }
                                } label: {
                                    HStack(spacing: 10) {
                                        NativeAvatar(raw: f.avatar).frame(width: 34, height: 34)
                                        Text(f.name).font(.subheadline.bold()).foregroundStyle(Color.cortexText)
                                        Spacer()
                                        Image(systemName: picked.contains(f.name) ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(picked.contains(f.name) ? Color.cortexPurple : Color.secondary)
                                    }
                                }
                            }
                        }
                        if let error {
                            Section { Text(error).font(.footnote).foregroundStyle(.orange) }
                        }
                    }
                }
            }
            .navigationTitle("New group")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Create") { Task { await create() } }
                        .font(.body.bold())
                        .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || picked.isEmpty || creating)
                }
            }
        }
        .task { await loadFriends() }
    }

    private func loadFriends() async {
        do {
            let r = try await api.json("/api/friends")
            let rows = r["friends"] as? [[String: Any]] ?? []
            friends = rows.compactMap { row in
                guard let name = row["username"] as? String else { return nil }
                return (name, row["avatar"] as? String)
            }
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    private func create() async {
        creating = true
        defer { creating = false }
        do {
            _ = try await api.json("/api/groups", method: "POST",
                                   body: ["title": title.trimmingCharacters(in: .whitespaces),
                                          "members": Array(picked)])
            onCreated()
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}

// MARK: - Csoport-beszélgetés

struct GroupThreadView: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let group: ChatThread
    @EnvironmentObject private var api: APIClient
    @Environment(\.dismiss) private var dismiss
    @State private var messages: [ChatMessage] = []
    @State private var draft = ""
    @State private var error: String?
    @State private var loading = true
    @State private var picked: PhotosPickerItem?
    @State private var attaching = false
    @State private var showingMembers = false
    @State private var viewer: ViewerItem?
    // 4.1.1: lazy képbetöltés.
    @State private var loadingImages: Set<Int> = []
    @State private var loadedImages: [Int: String] = [:]
    @State private var gifs = false
    @FocusState private var composerFocused: Bool
    // 4.2.0: hangüzenet-felvétel, küldés-állapot, görgetés-a-legaljára.
    @StateObject private var voiceRecorder = VoiceNoteRecorder()
    @State private var sending = false
    @State private var awayFromBottom = false

    private var canSend: Bool {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        return !text.isEmpty && text.count <= 2000
    }

    var body: some View {
        VStack(spacing: 0) {
            // 4.1.3: fókusz-mód fejléc (bezárás + verzió + tagok).
            ChatFocusHeader(title: group.display, onMembers: { showingMembers = true })
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        if loading && messages.isEmpty {
                            ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                        }
                        if messages.isEmpty && !loading {
                            Text("Say hi — this is the start of the group.")
                                .font(.subheadline).foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity).padding(.top, 40)
                        }
                        ForEach(Array(messages.enumerated()), id: \.element.id) { index, message in
                            groupBubble(message, prev: index > 0 ? messages[index - 1] : nil)
                                .id(message.id)
                        }
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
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
        .sheet(isPresented: $showingMembers) {
            NavigationStack { GroupMembersSheet(group: group, onLeft: { dismiss() }) }
        }
        .sheet(isPresented: $gifs) {
            GifPickerSheet { payload in Task { await sendImagePayload(payload) } }
        }
        .sheet(item: $viewer) { item in ImageViewerSheet(image: item.image) }
        .refreshable { await load(markRead: true) }
        .task { await load(markRead: true) }
    }

    @ViewBuilder
    private func groupBubble(_ message: ChatMessage, prev: ChatMessage?) -> some View {
        let mine = message.mine
        let newSender = !mine && (prev == nil || prev?.sender != message.sender)
        VStack(alignment: mine ? .trailing : .leading, spacing: 3) {
            if let sender = message.sender, !mine, newSender {
                Text(sender).font(.system(size: 10, weight: .black))
                    .foregroundStyle(Color.cortexPurple)
                    .padding(.leading, 4)
            }
            HStack(alignment: .bottom, spacing: 6) {
                if mine { Spacer(minLength: 60) }
                if !mine, newSender {
                    NativeAvatar(raw: nil).frame(width: 24, height: 24)
                }
                bubbleBody(message)
                    .contextMenu {
                        if !message.text.isEmpty {
                            Button { UIPasteboard.general.string = message.text } label: { Label("Copy", systemImage: "doc.on.doc") }
                        }
                    }
                if !mine { Spacer(minLength: 60) }
            }
            Text(time(message.at))
                .font(.system(size: 9)).foregroundStyle(.secondary)
                .padding(.horizontal, 6)
        }
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
    }

    @ViewBuilder
    private func bubbleBody(_ message: ChatMessage) -> some View {
        let mine = message.mine
        // 4.2.0: hangüzenet-buborék a csoportban is (a webes hangüzenetek eddig itt nem jelentek meg).
        if message.isVoice, let audio = message.image {
            VoiceNoteBubble(dataURL: audio)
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
                .onTapGesture { viewer = ViewerItem(image: image) }
        } else if message.imageRemote {
            // 4.2.0: automatikus betöltés megjelenéskor (hangnál wave-placeholder).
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
        } else {
            chatLinked(message.text)
                .font(.subheadline)
                .foregroundStyle(Color.cortexText)
                .padding(10)
                .background(mine ? AnyShapeStyle(Color.cortexPurple.opacity(0.9)) : AnyShapeStyle(Color.white.opacity(0.07)),
                            in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var composer: some View {
        VStack(spacing: 0) {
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
                VoiceRecordBar(recorder: voiceRecorder) { payload in Task { await pushImage(payload) } }
            } else {
            HStack(alignment: .bottom, spacing: 8) {
                Button { voiceRecorder.start() } label: {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.cortexPurple)
                        .frame(width: 38, height: 38)
                        .background(Color.white.opacity(0.06), in: Circle())
                }
                .disabled(!api.signedIn)
                .accessibilityLabel("Record voice message")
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

    // 4.1.1: régi kép/GIF betöltése koppintásra (csoport-változat).
    private func loadRemoteImage(_ message: ChatMessage) async {
        guard message.image == nil, message.imageRemote, !loadingImages.contains(message.id), await api.ensureSession() else { return }
        loadingImages.insert(message.id)
        defer { loadingImages.remove(message.id) }
        do {
            let r = try await api.json("/api/messages/image",
                                       query: ["id": String(message.id), "group": String(group.id)])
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

    // 4.1.2: URL-ek kattinthatók a csoport-buborékokban is.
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

    private func time(_ date: Date?) -> String {
        guard let date else { return "" }
        return date.formatted(date: .omitted, time: .shortened)
    }

    private func load(markRead: Bool) async {
        guard await api.ensureSession() else { return }
        do {
            let r = try await api.json("/api/groups/\(group.id)/messages")
            let fresh = (r["messages"] as? [[String: Any]] ?? []).compactMap { row -> ChatMessage? in
                guard var m = ChatMessage(row) else { return nil }
                if m.image == nil, let cached = loadedImages[m.id] { m.image = cached }
                return m
            }
            let pending = messages.filter { $0.id < 0 }
            messages = fresh + pending
            error = nil
            if markRead {
                _ = try? await api.json("/api/groups/\(group.id)/read", method: "POST", body: [:])
            }
        } catch {
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
        loading = false
    }

    private func send() async {
        let text = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, text.count <= 2000, !sending else { return }
        sending = true
        defer { sending = false }
        draft = ""
        let pending = ChatMessage(pending: text)
        messages.append(pending)
        do {
            _ = try await api.json("/api/groups/\(group.id)/messages", method: "POST", body: ["body": text])
            messages.removeAll { $0.id == pending.id }
            await load(markRead: true)
        } catch {
            if let index = messages.firstIndex(where: { $0.id == pending.id }) {
                messages.remove(at: index)
            }
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }

    private func sendImage(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        attaching = true
        defer { attaching = false }
        guard let raw = try? await item.loadTransferable(type: Data.self),
              let payload = ChatAttachment.prepare(raw) else {
            error = "That image is too large — pick a smaller photo or a GIF under 250 KB."
            return
        }
        await pushImage(payload)
    }

    private func sendImagePayload(_ raw: String) async {
        attaching = true
        defer { attaching = false }
        let payload = await gifResolvedPayload(raw, api: api)
        await pushImage(payload)
    }

    private func pushImage(_ payload: String) async {
        let pending = ChatMessage(pending: "", image: payload)
        messages.append(pending)
        do {
            _ = try await api.json("/api/groups/\(group.id)/messages", method: "POST", body: ["image": payload])
            messages.removeAll { $0.id == pending.id }
            await load(markRead: true)
        } catch {
            messages.removeAll { $0.id == pending.id }
            if !(error is CancellationError), !Task.isCancelled { self.error = error.localizedDescription }
        }
    }
}

// MARK: - Csoport tagjai (hozzáadás / törlés / kilépés)

struct GroupMembersSheet: View {
    let group: ChatThread
    let onLeft: () -> Void
    @EnvironmentObject private var api: APIClient
    @Environment(\.dismiss) private var dismiss
    @State private var members: [(id: Int, name: String, avatar: String?, role: String)] = []
    @State private var myId = 0
    @State private var ownerId = 0
    @State private var search = ""
    @State private var results: [(id: Int, name: String, avatar: String?)] = []
    @State private var loading = true
    @State private var error: String?

    var body: some View {
        Group {
            if loading {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                Form {
                    Section("Members (\(members.count))") {
                        ForEach(members, id: \.id) { m in
                            HStack(spacing: 10) {
                                NativeAvatar(raw: m.avatar).frame(width: 32, height: 32)
                                Text(m.name).font(.subheadline.bold()).foregroundStyle(Color.cortexText)
                                if m.id == myId { Text("(you)").font(.caption).foregroundStyle(.secondary) }
                                Spacer()
                                if m.role == "owner" {
                                    Text("OWNER").font(.system(size: 8, weight: .black))
                                        .foregroundStyle(Color.cortexPurple)
                                        .padding(.horizontal, 6).padding(.vertical, 3)
                                        .background(Color.cortexPurple.opacity(0.16), in: Capsule())
                                } else if myId == ownerId {
                                    Button {
                                        Task { await remove(m.id) }
                                    } label: {
                                        Image(systemName: "trash").font(.footnote).foregroundStyle(.red)
                                    }
                                }
                            }
                        }
                    }
                    if myId == ownerId {
                        Section("Add members") {
                            TextField("Search users…", text: $search)
                                .onChange(of: search) { _, _ in Task { await searchUsers() } }
                            ForEach(results, id: \.id) { u in
                                HStack(spacing: 10) {
                                    NativeAvatar(raw: u.avatar).frame(width: 32, height: 32)
                                    Text(u.name).font(.subheadline.bold()).foregroundStyle(Color.cortexText)
                                    Spacer()
                                    Button {
                                        Task { await add(u.name) }
                                    } label: {
                                        Image(systemName: "plus.circle.fill").foregroundStyle(Color.cortexPurple)
                                    }
                                }
                            }
                        }
                    }
                    Section {
                        Button(role: .destructive) {
                            Task { await leave() }
                        } label: {
                            Text("Leave group").font(.subheadline.bold())
                        }
                    }
                    if let error {
                        Section { Text(error).font(.footnote).foregroundStyle(.orange) }
                    }
                }
            }
        }
        .navigationTitle("Members")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Done") { dismiss() } } }
        .task { await load() }
    }

    private func load() async {
        do {
            if let me = try await api.json("/api/auth/me")["user"] as? [String: Any] {
                myId = me["id"] as? Int ?? 0
            }
            let r = try await api.json("/api/groups/\(group.id)")
            let rows = r["members"] as? [[String: Any]] ?? []
            members = rows.compactMap { row in
                guard let id = row["user_id"] as? Int, let name = row["username"] as? String else { return nil }
                return (id, name, row["avatar"] as? String, row["role"] as? String ?? "member")
            }
            ownerId = members.first { $0.role == "owner" }?.id ?? 0
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    private func searchUsers() async {
        let q = search.trimmingCharacters(in: .whitespaces)
        guard q.count >= 2 else { results = []; return }
        try? await Task.sleep(for: .seconds(0.35))
        guard q.trimmingCharacters(in: .whitespaces) == search.trimmingCharacters(in: .whitespaces) else { return }
        do {
            let r = try await api.json("/api/user/search", query: ["q": q])
            let rows = r["users"] as? [[String: Any]] ?? []
            let have = Set(members.map { $0.name.lowercased() })
            results = rows.compactMap { row in
                guard let id = row["id"] as? Int, let name = row["username"] as? String,
                      name.lowercased() != myUsername().lowercased(), !have.contains(name.lowercased())
                else { return nil }
                return (id, name, row["avatar"] as? String)
            }
        } catch { results = [] }
    }

    private func myUsername() -> String {
        members.first { $0.id == myId }?.name ?? ""
    }

    private func add(_ name: String) async {
        do {
            _ = try await api.json("/api/groups/\(group.id)/members", method: "POST",
                                   body: ["usernames": [name]])
            search = ""; results = []
            await load()
        } catch { self.error = error.localizedDescription }
    }

    private func remove(_ id: Int) async {
        do {
            _ = try await api.json("/api/groups/\(group.id)/members/\(id)", method: "DELETE")
            await load()
        } catch { self.error = error.localizedDescription }
    }

    private func leave() async {
        do {
            _ = try await api.json("/api/groups/\(group.id)/leave", method: "POST", body: [:])
            dismiss()
            onLeft()
        } catch { self.error = error.localizedDescription }
    }
}
