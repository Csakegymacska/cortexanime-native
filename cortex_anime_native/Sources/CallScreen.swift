import AVFoundation
import ReplayKit
import SwiftUI
import WebRTC

// MARK: - Hívás-2.0 képernyő (4.0.0)
//
// Discord-szerű hívás: élő videó (kamera / partner képernyője), minőség-vezérlő,
// képernyő-megosztás, kamera-váltó. Csak ÚJ vizuális elem — a meglévő dizájnfájlok
// érintetlenek; a színek az app palettájából jönnek (CortexPalette).

struct RTCVideoBox: UIViewRepresentable {
    let track: RTCVideoTrack?

    func makeUIView(context: Context) -> RTCMTLVideoView {
        let view = RTCMTLVideoView(frame: .zero)
        view.videoContentMode = .scaleAspectFill
        return view
    }

    func updateUIView(_ view: RTCMTLVideoView, context: Context) {
        if context.coordinator.current !== track {
            context.coordinator.current?.remove(view)
            track?.add(view)
            context.coordinator.current = track
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }

    final class Coordinator {
        var current: RTCVideoTrack?
    }
}

struct CallScreenView: View {
    @ObservedObject private var engine = CallEngine.shared
    @State private var showWatch = false
    @State private var joining = false
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared

    var body: some View {
        ZStack {
            Color.cortexBlack.ignoresSafeArea()
            RadialGradient(colors: [Color.cortexPurple.opacity(0.24), .clear],
                           center: .top, startRadius: 40, endRadius: 620)
                .ignoresSafeArea()

            VStack(spacing: 18) {
                header
                if engine.isGroup { groupChips }
                if let invite = engine.watchInvite { watchInviteCard(invite) }
                if engine.phase == .incoming { incomingBody } else { liveBody }
            }
            .padding(.top, 14)
            .padding(.bottom, 26)
            .padding(.horizontal, 18)
            .sheet(isPresented: $showWatch) { GroupWatchSheet() }

            if let notice = engine.notice {
                VStack { Spacer(); Text(notice)
                    .font(.footnote.weight(.semibold)).foregroundStyle(Color.cortexText)
                    .padding(.horizontal, 16).padding(.vertical, 10)
                    .background(Color.cortexPanel, in: Capsule())
                    .padding(.bottom, 12) }
                    .transition(.opacity)
            }
        }
        .onChange(of: engine.notice) { _, value in
            guard value != nil else { return }
            Task {
                try? await Task.sleep(for: .seconds(3))
                if !Task.isCancelled { engine.notice = nil }
            }
        }
    }

    // MARK: fejléc

    private var header: some View {
        HStack(spacing: 12) {
            initialCircle(size: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(engine.isGroup
                     ? (engine.groupPeers.isEmpty ? AppLanguage.text(en: "Group call", hu: "Csoport hívás")
                                                  : AppLanguage.text(en: "Group call · \(engine.groupPeers.count + 1)", hu: "Csoport hívás · \(engine.groupPeers.count + 1) fő"))
                     : (engine.peer.name.isEmpty ? "CortexAnime" : engine.peer.name))
                    .font(.headline)
                    .foregroundStyle(Color.cortexText)
                Text(statusText).font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.cortexPurple)
            }
            Spacer(minLength: 0)
            if engine.phase == .active || engine.phase == .connecting {
                Button { showWatch = true } label: {
                    Image(systemName: "tv")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Color.cortexPurple)
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.08), in: Circle())
                }
                .accessibilityLabel(AppLanguage.text(en: "Watch together", hu: "Közös nézés"))
            }
            if engine.phase == .active {
                Text(timeText)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
        }
    }

    /// 6.0.0: csoport-tagok chips-sora (név + némítás/kamera jelzés élőben).
    private var groupChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(engine.groupPeers) { member in
                    HStack(spacing: 6) {
                        Circle().fill(Color.cortexPurple).frame(width: 8, height: 8)
                        Text(member.name)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Color.cortexText)
                        if engine.tiles[member.id]?.muted == true {
                            Image(systemName: "mic.slash.fill").font(.system(size: 10)).foregroundStyle(.secondary)
                        }
                        if engine.tiles[member.id]?.cameraOn == true {
                            Image(systemName: "video.fill").font(.system(size: 10)).foregroundStyle(Color.cortexPurple)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.cortexPanel, in: Capsule())
                }
            }
        }
    }

    /// 6.1.0: élő watch-party meghívó kártya a hívó képernyőn.
    private func watchInviteCard(_ invite: WatchInvite) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(AppLanguage.text(en: "\(invite.fromName) started a watch party",
                                  hu: "\(invite.fromName) közös nézést indított"))
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color.cortexPurple)
            Text("\(invite.title) · \(AppLanguage.text(en: "Episode", hu: ". rész")) \(invite.episode)")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Color.cortexText)
                .lineLimit(2)
            Button {
                joinInvite(invite)
            } label: {
                Text(joining
                     ? AppLanguage.text(en: "Opening…", hu: "Megnyitás…")
                     : AppLanguage.text(en: "Watch together", hu: "Közös nézés"))
                    .font(.system(size: 13, weight: .bold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(Color.cortexPurple, in: RoundedRectangle(cornerRadius: 11))
                    .foregroundStyle(.white)
            }
            .buttonStyle(.plain)
            .disabled(joining)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 14))
    }

    @MainActor private func joinInvite(_ invite: WatchInvite) {
        guard !joining else { return }
        joining = true
        Task {
            defer { joining = false }
            do {
                guard let api = APIClient.shared else {
                    throw AppFailure.message(AppLanguage.text(en: "Not signed in.", hu: "Nem vagy bejelentkezve."))
                }
                let catalog = CatalogModel(api: api)
                let anime = Anime(json: ["id": invite.animeId, "title": invite.title, "status": "RELEASING"])!
                let info = try await catalog.resolve(anime, episode: invite.episode, language: "hun")
                var route = try catalog.route(for: anime, episode: invite.episode, language: "hun", info: info)
                route.partyRoom = invite.room
                engine.watchInvite = nil
                PlayerPresenter.shared.open(route)
            } catch {
                engine.notice = error.localizedDescription
            }
        }
    }

    private var statusText: String {
        switch engine.phase {
        case .idle: return ""
        case .dialing: return AppLanguage.text(en: "Calling…", hu: "Hívás…")
        case .incoming: return engine.isVideo ? AppLanguage.text(en: "Incoming video call", hu: "Bejövő videóhívás") : AppLanguage.text(en: "Incoming call", hu: "Bejövő hívás")
        case .connecting: return AppLanguage.text(en: "Connecting…", hu: "Kapcsolódás…")
        case .active:
            if engine.peerSharing { return AppLanguage.text(en: "Sharing screen", hu: "A partner képernyőjét nézed") }
            if engine.peerCameraOn { return AppLanguage.text(en: "Camera on", hu: "A partner kamerája él") }
            return AppLanguage.text(en: "Connected", hu: "Kapcsolat él")
        case .ended(let reason): return reason
        }
    }

    private var timeText: String {
        String(format: "%02d:%02d", engine.duration / 60, engine.duration % 60)
    }

    private func initialCircle(size: CGFloat) -> some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Color.cortexPurple.opacity(0.7), Color.cortexPurple.opacity(0.35)],
                                         startPoint: .topLeading, endPoint: .bottomTrailing))
            Text(String((engine.peer.name.isEmpty ? "C" : engine.peer.name).prefix(1)).uppercased())
                .font(.system(size: size * 0.4, weight: .heavy))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }

    // MARK: élő tartalom

    private var liveBody: some View {
        VStack(spacing: 18) {
            videoStage
                .frame(maxWidth: .infinity)
                .frame(maxHeight: .infinity)
            controlDeck
        }
    }

    @ViewBuilder private var videoStage: some View {
        if let remote = engine.remoteVideo, engine.phase == .active {
            ZStack(alignment: .topTrailing) {
                RTCVideoBox(track: remote)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(Color.cortexPurple.opacity(0.35), lineWidth: 1))
                if engine.cameraOn, let local = engine.localVideo {
                    RTCVideoBox(track: local)
                        .frame(width: 104, height: 148)
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(Color.cortexPurple.opacity(0.55), lineWidth: 1))
                        .padding(10)
                        .shadow(color: .black.opacity(0.5), radius: 8)
                }
            }
            .padding(.horizontal, 4)
        } else {
            VStack(spacing: 14) {
                ZStack {
                    Circle().strokeBorder(Color.cortexPurple.opacity(0.35), lineWidth: 2)
                        .frame(width: 148, height: 148)
                    initialCircle(size: 128)
                        .shadow(color: Color.cortexPurple.opacity(0.4), radius: 18)
                }
                Text(engine.peer.name.isEmpty ? "CortexAnime" : engine.peer.name)
                    .font(.title2.bold()).foregroundStyle(Color.cortexText)
                if engine.phase == .dialing || engine.phase == .connecting {
                    ProgressView().tint(Color.cortexPurple)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    // MARK: bejövő hívás

    private var incomingBody: some View {
        VStack(spacing: 26) {
            Spacer()
            ZStack {
                Circle().strokeBorder(Color.cortexPurple.opacity(0.4), lineWidth: 2)
                    .frame(width: 168, height: 168)
                    .pulseRing()
                initialCircle(size: 144)
                    .shadow(color: Color.cortexPurple.opacity(0.45), radius: 22)
            }
            Text(engine.peer.name)
                .font(.title.bold()).foregroundStyle(Color.cortexText)
            Text(statusText).font(.subheadline.weight(.semibold)).foregroundStyle(Color.cortexPurple)
            Spacer()
            HStack(spacing: 28) {
                Button { engine.declineIncoming() } label: {
                    Image(systemName: "phone.down.fill")
                        .font(.system(size: 26, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 78, height: 78)
                        .background(Color.red, in: Circle())
                        .shadow(color: Color.red.opacity(0.5), radius: 16)
                }
                .buttonStyle(LiquidPress())
                .accessibilityLabel("Decline call")
                Button { engine.acceptIncoming() } label: {
                    Image(systemName: engine.isVideo ? "video.fill" : "phone.fill")
                        .font(.system(size: 26, weight: .bold)).foregroundStyle(.white)
                        .frame(width: 78, height: 78)
                        .background(Color.green, in: Circle())
                        .shadow(color: Color.green.opacity(0.5), radius: 16)
                }
                .buttonStyle(LiquidPress())
                .accessibilityLabel("Answer call")
            }
            .padding(.bottom, 26)
        }
    }

    // MARK: vezérlők

    private var controlDeck: some View {
        VStack(spacing: 14) {
            if engine.phase == .active && !engine.peerSharing {
                HStack(spacing: 6) {
                    chip(engine.peerMuted, "mic.slash.fill", AppLanguage.text(en: "Muted", hu: "Némítva"))
                    chip(engine.sharing, "rectangle.on.rectangle.angled", AppLanguage.text(en: "Sharing", hu: "Megosztás"))
                    chip(engine.cameraOn, "video.fill", AppLanguage.text(en: "Camera", hu: "Kamera"))
                }
            }
            HStack(spacing: 13) {
                deckButton(engine.muted ? "mic.slash.fill" : "mic.fill",
                           engine.muted ? AppLanguage.text(en: "Unmute", hu: "Némítás feloldása") : AppLanguage.text(en: "Mute", hu: "Némítás"),
                           on: engine.muted) { engine.toggleMute() }
                deckButton("speaker.slash.fill",
                           AppLanguage.text(en: "Deafen", hu: "Süketítés"),
                           on: engine.deafened) { engine.toggleDeafen() }
                deckButton(engine.speakerOn ? "hifispeaker.fill" : "hifispeaker",
                           AppLanguage.text(en: "Speaker", hu: "Hangszóró"),
                           on: engine.speakerOn) { engine.toggleSpeaker() }
                if engine.phase == .active {
                    qualityMenu
                }
            }
            HStack(spacing: 13) {
                if engine.isVideo {
                    deckButton(engine.cameraOn ? "video.fill" : "video.slash.fill",
                               AppLanguage.text(en: "Camera", hu: "Kamera"),
                               on: engine.cameraOn) { engine.toggleCamera() }
                    deckButton("arrow.triangle.2.circlepath.camera.fill",
                               AppLanguage.text(en: "Flip", hu: "Váltás"),
                               on: false) { engine.flipCamera() }
                }
                deckButton(engine.sharing ? "stop.fill" : "rectangle.on.rectangle.angled",
                           engine.sharing ? AppLanguage.text(en: "Stop share", hu: "Megosztás leállítása") : AppLanguage.text(en: "Share screen", hu: "Képernyő megosztása"),
                           on: engine.sharing) { engine.toggleShare() }
                Button {
                    engine.hangUp()
                } label: {
                    Label(AppLanguage.text(en: "End", hu: "Vége"), systemImage: "phone.down.fill")
                        .font(.headline).foregroundStyle(.white)
                        .padding(.horizontal, 26).padding(.vertical, 16)
                        .background(Color.red, in: Capsule())
                        .shadow(color: Color.red.opacity(0.45), radius: 14)
                }
                .buttonStyle(LiquidPress())
                .accessibilityLabel("Hang up")
            }
        }
    }

    private func chip(_ on: Bool, _ icon: String, _ label: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold))
            Text(label).font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(on ? Color.white : Color.cortexText.opacity(0.55))
        .padding(.horizontal, 9).padding(.vertical, 5)
        .background(on ? Color.cortexPurple : Color.cortexPanel, in: Capsule())
    }

    private func deckButton(_ icon: String, _ label: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(on ? Color.white : Color.cortexText)
                    .frame(width: 58, height: 58)
                    .background(on ? Color.cortexPurple : Color.cortexPanel, in: Circle())
                    .overlay(Circle().strokeBorder(on ? Color.cortexPurple : Color.white.opacity(0.14), lineWidth: 1))
                    .shadow(color: on ? Color.cortexPurple.opacity(0.45) : .clear, radius: 12)
                Text(label).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
                    .lineLimit(1).frame(maxWidth: 74)
            }
        }
        .buttonStyle(LiquidPress())
    }

    private var qualityMenu: some View {
        Menu {
            ForEach(CallQuality.allCases) { q in
                Button {
                    engine.setQuality(q)
                } label: {
                    if engine.quality == q {
                        Label(q.label, systemImage: "checkmark")
                    } else {
                        Text(q.label)
                    }
                }
            }
        } label: {
            VStack(spacing: 6) {
                Image(systemName: "gauge.with.dots.needle.50percent")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(Color.cortexText)
                    .frame(width: 58, height: 58)
                    .background(Color.cortexPanel, in: Circle())
                    .overlay(Circle().strokeBorder(Color.white.opacity(0.14), lineWidth: 1))
                Text(engine.quality.label).font(.system(size: 10, weight: .semibold)).foregroundStyle(.secondary)
            }
        }
    }
}

// MARK: - pulzáló gyűrű a bejövő híváshoz

private struct PulseRing: ViewModifier {
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .scaleEffect(on ? 1.12 : 1.0)
            .opacity(on ? 0.35 : 0.8)
            .animation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true), value: on)
            .onAppear { on = true }
    }
}

private extension View {
    func pulseRing() -> some View { modifier(PulseRing()) }
}

/// 6.1.0: Watch Together indító a csoport-hívásból — keresés/katalógus, epizód, party-szoba.
struct GroupWatchSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var items: [[String: Any]] = []
    @State private var selected: [String: Any]? = nil
    @State private var episode = 1
    @State private var loading = true
    @State private var starting = false
    @State private var error = ""

    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 12) {
                TextField(AppLanguage.text(en: "Search anime…", hu: "Anime keresése…"), text: $query)
                    .font(.subheadline)
                    .textFieldStyle(.roundedBorder)
                    .textInputAutocapitalization(.never)
                    .onSubmit { Task { await load() } }
                if starting {
                    VStack(spacing: 10) {
                        Spacer(); ProgressView()
                        Text(AppLanguage.text(en: "Opening the room and the player…", hu: "Szoba és lejátszó megnyitása…"))
                            .font(.footnote).foregroundStyle(.secondary)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 8) {
                            ForEach(Array(items.enumerated()), id: \.offset) { _, row in
                                let id = row["id"] as? Int ?? 0
                                let title = row["title"] as? String ?? ""
                                Button {
                                    selected = row
                                    let current = row["currentEpisodes"] as? Int ?? row["episodes"] as? Int ?? 1
                                    episode = min(max(1, episode), max(1, current))
                                } label: {
                                    HStack {
                                        Text(title)
                                            .font(.subheadline.bold())
                                            .foregroundStyle(selected?["id"] as? Int == id ? Color.cortexPurple : Color.cortexText)
                                            .lineLimit(1)
                                        Spacer()
                                        if selected?["id"] as? Int == id {
                                            Image(systemName: "checkmark.circle.fill").foregroundStyle(Color.cortexPurple)
                                        }
                                    }
                                    .padding(12)
                                    .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                            if !loading && items.isEmpty {
                                Text(AppLanguage.text(en: "No results.", hu: "Nincs találat."))
                                    .font(.footnote).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    if selected != nil {
                        episodeRow
                        startButton
                    }
                    if !error.isEmpty {
                        Text(error).font(.footnote).foregroundStyle(.red)
                    }
                }
            }
            .padding(16)
            .navigationTitle(AppLanguage.text(en: "Watch together", hu: "Közös nézés"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button(AppLanguage.text(en: "Close", hu: "Bezár")) { dismiss() } } }
        }
        .task { await load() }
    }

    private var episodeRow: some View {
        HStack {
            Text(AppLanguage.text(en: "Episode", hu: "Epizód"))
                .font(.subheadline.bold()).foregroundStyle(Color.cortexText)
            Spacer()
            Button { if episode > 1 { episode -= 1 } } label: {
                Image(systemName: "minus.circle.fill").font(.title3).foregroundStyle(Color.cortexPurple)
            }
            Text("\(episode)").font(.subheadline.bold().monospacedDigit()).foregroundStyle(Color.cortexText)
            Button { episode += 1 } label: {
                Image(systemName: "plus.circle.fill").font(.title3).foregroundStyle(Color.cortexPurple)
            }
        }
        .padding(12)
        .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 12))
    }

    private var startButton: some View {
        Button { Task { await start() } } label: {
            Text(AppLanguage.text(en: "Start watch party", hu: "Közös nézés indítása"))
                .font(.subheadline.bold())
                .frame(maxWidth: .infinity)
                .padding(12)
                .background(Color.cortexPurple, in: RoundedRectangle(cornerRadius: 12))
                .foregroundStyle(.white)
        }
    }

    private func load() async {
        loading = true; error = ""; selected = nil
        do {
            guard let api = APIClient.shared else {
                throw AppFailure.message(AppLanguage.text(en: "Not signed in.", hu: "Nem vagy bejelentkezve."))
            }
            let q = query.trimmingCharacters(in: .whitespaces)
            let path = q.isEmpty ? "/api/ai/catalog?page=1&limit=24"
                                 : "/api/ai/search?q=\(q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? q)&lang=hu&limit=24"
            let rows = try await api.json(path)
            let list = (rows["items"] as? [[String: Any]]) ?? (rows["results"] as? [[String: Any]]) ?? []
            items = list.filter { ($0["id"] as? Int ?? 0) > 0 }
        } catch {
            self.error = error.localizedDescription
        }
        loading = false
    }

    @MainActor private func start() async {
        guard let sel = selected, let id = sel["id"] as? Int, let title = sel["title"] as? String else { return }
        starting = true; error = ""
        defer { starting = false }
        do {
            guard let api = APIClient.shared else {
                throw AppFailure.message(AppLanguage.text(en: "Not signed in.", hu: "Nem vagy bejelentkezve."))
            }
            let created = try await api.json("/api/watchparty/create", method: "POST",
                                             body: ["name": api.user?.username ?? "Host", "animeId": id, "episode": episode])
            guard let room = created["roomId"] as? String else {
                throw AppFailure.message(AppLanguage.text(en: "The room could not be created.", hu: "A szoba nem hozható létre."))
            }
            let catalog = CatalogModel(api: api)
            let anime = Anime(json: ["id": id, "title": title,
                                     "episodes": sel["episodes"] as? Int ?? 0,
                                     "currentEpisodes": sel["currentEpisodes"] as? Int ?? sel["episodes"] as? Int ?? 0,
                                     "status": sel["status"] as? String ?? "RELEASING"])!
            let info = try await catalog.resolve(anime, episode: episode, language: "hun")
            var route = try catalog.route(for: anime, episode: episode, language: "hun", info: info)
            route.partyRoom = room
            CallEngine.shared.sendWatchInvite(room: room, animeId: id, title: title, episode: episode)
            PlayerPresenter.shared.open(route)
            dismiss()
        } catch {
            self.error = error.localizedDescription
        }
    }
}
