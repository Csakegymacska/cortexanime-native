import AVFoundation
import PhotosUI
import SwiftUI

// MARK: - Chat extras (1.6-os csomag)
//
// Megosztott epizód-, party- és hívás-kártyák, hangjegyzet-buborék.
// (4.0.0: a régi walkie-talkie „Cortex Call" képernyő kikerült — a hívások
// a CallEngine/CallScreen WebRTC-rendszeren futnak, /api/calls jelzéssel.)

/// Folyadék-nyomás: a gomb nyomásra finoman megnyúlik (iOS 26-os interakciós nyelv).
struct LiquidPress: ButtonStyle {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.955 : 1)
            .brightness(configuration.isPressed ? 0.035 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: configuration.isPressed)
    }
}

/// Megosztott tartalom felismerése az üzenet szövegéből.
enum ShareCard: Equatable {
    case episode(aid: Int, ep: Int, title: String)
    case party(code: String)
    case call(code: String)

    static func parse(_ text: String) -> ShareCard? {
        if text.hasPrefix("@ep:") {
            let rest = String(text.dropFirst(4))
            let parts = rest.split(separator: "#", maxSplits: 1)
            let idEp = parts.first.map(String.init) ?? ""
            let title = parts.count > 1 ? String(parts[1]) : "Episode"
            let nums = idEp.split(separator: "/")
            guard nums.count == 2, let aid = Int(nums[0]), let ep = Int(nums[1]) else { return nil }
            return .episode(aid: aid, ep: ep, title: title)
        }
        if text.hasPrefix("@party:") {
            return .party(code: String(text.dropFirst(7)).uppercased())
        }
        if text.hasPrefix("@call:") {
            return .call(code: String(text.dropFirst(6)).uppercased())
        }
        return nil
    }
}

// MARK: - Megosztott kártyák

struct ShareCardView: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let card: ShareCard
    var mine: Bool

    var body: some View {
        switch card {
        case let .episode(aid, ep, title):
            NavigationLink { NativeLinkedDetail(id: aid) } label: {
                HStack(spacing: 11) {
                    Image(systemName: "play.rectangle.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Color.cortexPurple)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).font(.subheadline.bold()).lineLimit(1)
                        Text("Episode \(ep) · tap to open").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
                }
                .padding(12)
                .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
        case let .party(code):
            NavigationLink { NativeWatchParty(party: WatchPartyModel()) } label: {
                HStack(spacing: 11) {
                    Image(systemName: "person.3.fill").font(.system(size: 20))
                        .foregroundStyle(Color.cortexPurple)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Watch party invite").font(.subheadline.bold())
                        Text("Code \(code) · tap to join").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.tertiary)
                }
                .padding(12)
                .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(.plain)
        case let .call(code):
            HStack(spacing: 11) {
                Image(systemName: "phone.fill").font(.system(size: 20)).foregroundStyle(.green)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Call started").font(.subheadline.bold())
                    Text("Code \(code) · tap the phone icon to talk").font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(12)
            .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}

// MARK: - Hangjegyzet-buborék

struct VoiceNoteBubble: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let dataURL: String
    @State private var playing = false
    @State private var player: AVAudioPlayer?

    private var bytes: Data? {
        guard let comma = dataURL.firstIndex(of: ",") else { return nil }
        return Data(base64Encoded: String(dataURL[dataURL.index(after: comma)...]))
    }

    var body: some View {
        HStack(spacing: 10) {
            Button {
                if playing {
                    player?.stop(); playing = false
                } else {
                    guard let bytes else { return }
                    try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .default)
                    if let p = try? AVAudioPlayer(data: bytes) {
                        player = p; p.play(); playing = true
                        Task { try? await Task.sleep(for: .seconds(p.duration + 0.2)); playing = false }
                    }
                }
            } label: {
                Image(systemName: playing ? "stop.fill" : "play.fill")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Color.cortexText)
                    .frame(width: 38, height: 38)
                    .background(Color.cortexPurple, in: Circle())
            }
            .buttonStyle(LiquidPress())
            HStack(spacing: 3) {
                ForEach(0..<18, id: \.self) { i in
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.cortexPurple.opacity(playing ? 0.85 : 0.4))
                        .frame(width: 3, height: 8 + CGFloat((i * 7) % 16))
                }
            }
            Text("Voice").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10).padding(.vertical, 8)
        .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

// MARK: - Epizód-megosztó lap

struct EpisodeSharePicker: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var catalog: CatalogModel
    @Environment(\.dismiss) private var dismiss
    var onPick: (Anime) -> Void
    @State private var query = ""

    private var rows: [Anime] {
        query.isEmpty ? Array(catalog.titles.prefix(40))
            : catalog.titles.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List(rows) { anime in
                Button {
                    onPick(anime); dismiss()
                } label: {
                    HStack(spacing: 10) {
                        AsyncImage(url: anime.cover) { phase in
                            if case .success(let img) = phase { img.resizable().scaledToFill() }
                            else { Color.cortexPanel }
                        }
                        .frame(width: 44, height: 62)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(anime.title).font(.subheadline.bold()).lineLimit(2)
                            Text("\(anime.episodes) episodes").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                .listRowBackground(Color.cortexBlack)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Color.cortexBlack)
            .searchable(text: $query, prompt: "Search anime")
            .navigationTitle("Share an episode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } }
            }
        }
    }
}

// MARK: - Party meghívó lap

struct PartyInviteSheet: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @Environment(\.dismiss) private var dismiss
    var onSend: (String) -> Void
    @State private var code = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Watch party code") {
                    TextField("ABC123", text: $code)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                }
                Section {
                    Button("Send invite") {
                        let clean = code.trimmingCharacters(in: .whitespaces).uppercased()
                        guard !clean.isEmpty else { return }
                        onSend(clean); dismiss()
                    }
                    .disabled(code.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .navigationTitle("Invite to watch party")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Close") { dismiss() } } }
        }
    }
}
