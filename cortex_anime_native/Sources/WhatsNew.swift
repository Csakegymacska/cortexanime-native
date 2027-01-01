import SwiftUI

// MARK: - What's New (dinamikus, 2.2.4+)
//
// A sheet tartalma mostantól a kiadási manifestből él (/api/app/version → ios.notes),
// így minden frissítésnél magától frissül — nincs többé beégetett verzió-lista.
// A manifest magyar blokkja (🇭🇺) elsőbbséget élvez; ha a manifest nem elérhető
// (offline, szerverhiba), a beépített tartalék-lista ugrik be.
//
// A hívási helyek (App, AdaptiveShell, Profile) a `WhatsNew.key` UserDefaults
// jelzőt és a `WhatsNewView(onDone:)`-t várják — a kulcs verziónként más, így
// minden frissítés után egyszer magától megjelenik; a Profilból újra megnyitható.

enum WhatsNew {
    /// Az app verziója a bundle-ből — a Profil menü és a sheet fejléce ezt mutatja.
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.2.4"
    }

    /// Verziónként más kulcs, így minden frissítés után egyszer magától megjelenik.
    static var key: String { "whatsnew.\(version).seen" }

    /// Beépített tartalék — amíg a manifest nem jön meg, vagy ha az üres.
    static var items: [(symbol: String, title: String, detail: String)] {
        [
            ("tv.fill", "TV switches without waiting (6.5.6)",
             "The next two programmes preload during the last five minutes, so rolling into the next item is instant — no loading spinner at the switch."),
            ("tv.fill", "TV player, cleaned up (6.5.5)",
             "Live TV has no pause or seeking anymore — instead it shows what's coming next, and swiping down in the player opens the programme guide."),
            ("tv.fill", "Live TV now stays live (6.5.4)",
             "The TV player resyncs to the broadcast, rolls into the next programme by itself at the end, and shows the sponsor breaks like the website."),
            ("tv.fill", "TV tab tidied up (6.5.3)",
             "Mobile layout fixes on the TV tab, plus a heads-up card for what's coming next in the last five minutes of the live programme."),
            ("tv.fill", "CortexAnime TV is here",
             "The 24/7 community broadcast joins the app: live programme guide and playback from the live point, in the native player."),
            ("app.badge.fill", "App icon switching fixed",
             "All 8 icon themes now apply and persist after relaunch, and the picker previews render."),
            ("lock.iphone", "Lock screen controls",
             "Play/pause, ±10 s skip and scrubbing from the Lock Screen and Control Center."),
            ("magnifyingglass", "Adult content in search",
             "Hentai and Erotica join the genre filter once \"Include adult content\" is on in Settings."),
            ("arrow.down.circle.fill", "Stronger offline downloads",
             "Longer automatic retry ladder (8/25/60/180/420 s) before a transfer gives up."),
            ("play.circle.fill", "Smarter player",
             "Five automatic recovery attempts with growing backoff when a stream host stalls."),
            ("bell.badge.fill", "Fuller episode alerts",
             "The airing calendar now schedules the next several episodes of every followed series."),
            ("square.grid.2x2.fill", "Fresher widgets",
             "The Latest airings widget refreshes more eagerly and its gallery preview shows a sample."),
            ("gift.fill", "This sheet",
             "What's new now reads its list from the release notes — updates greet you in Hungarian first.")
        ]
    }

    /// Manifest notes → (szimbólum, cím, leírás) kártyák. A 🇭🇺 blokk a fő lista;
    /// a 🇬🇧 blokk csak akkor lép be, ha magyar blokk nincs.
    static func items(fromNotes notes: [String]) -> [(symbol: String, title: String, detail: String)] {
        var hungarian: [String] = [], collecting = false
        for raw in notes {
            let line = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.hasPrefix("🇭🇺") { collecting = true; continue }
            if line.hasPrefix("🇬🇧") { collecting = false; continue }
            if collecting, !line.isEmpty { hungarian.append(line) }
        }
        let chosen = !hungarian.isEmpty
            ? hungarian
            : notes.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { $0.hasPrefix("•") }
        return chosen.compactMap { raw -> (String, String, String)? in
            guard raw.hasPrefix("•") else { return nil }
            let body = String(raw.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !body.isEmpty else { return nil }
            let symbol: String
            if body.contains("ikon") || body.lowercased().contains("icon") { symbol = "app.badge.fill" }
            else if body.contains("Zárképernyő") || body.lowercased().contains("lock") { symbol = "lock.iphone" }
            else if body.contains("Keres") || body.lowercased().contains("search") { symbol = "magnifyingglass" }
            else if body.contains("letölt") || body.lowercased().contains("download") { symbol = "arrow.down.circle.fill" }
            else if body.contains("lejátsz") || body.lowercased().contains("player") { symbol = "play.circle.fill" }
            else if body.contains("értesít") || body.lowercased().contains("alert") || body.lowercased().contains("notification") { symbol = "bell.badge.fill" }
            else if body.lowercased().contains("widget") { symbol = "square.grid.2x2.fill" }
            else { symbol = "sparkles" }
            if let colon = body.firstIndex(of: ":") {
                let title = String(body[..<colon]).trimmingCharacters(in: .whitespaces)
                let detail = String(body[body.index(after: colon)...]).trimmingCharacters(in: .whitespaces)
                if !title.isEmpty, !detail.isEmpty { return (symbol, title, detail) }
            }
            return (symbol, String(body.prefix(44)), body.count > 44 ? String(body.dropFirst(44)) : "")
        }
    }
}

struct WhatsNewView: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    var onDone: () -> Void = {}
    @Environment(\.dismiss) private var dismiss
    /// Előbb a beépített tartalék látszik, majd ha megérkezik a manifest, a
    /// kártyák a friss kiadási jegyzetekre váltanak.
    @State private var liveItems: [(symbol: String, title: String, detail: String)] = WhatsNew.items
    @State private var fromServer = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(AppLanguage.text(en:"Version \(WhatsNew.version)",hu:"\(WhatsNew.version) verzió")).font(.caption.bold()).tracking(1.1)
                            .foregroundStyle(Color.cortexPurple)
                        Text(AppLanguage.tr("What's new")).font(.system(size: 30, weight: .black))
                    }
                    ForEach(Array(liveItems.enumerated()), id: \.offset) { _, item in
                        HStack(alignment: .top, spacing: 13) {
                            Image(systemName: item.symbol)
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundStyle(Color.cortexPurple)
                                .frame(width: 34, height: 34)
                                .background(Color.cortexPurple.opacity(0.14),
                                            in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(item.title).font(.subheadline.bold())
                                if !item.detail.isEmpty {
                                    Text(item.detail).font(.caption).foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                    Button {
                        UserDefaults.standard.set(true, forKey: WhatsNew.key)
                        onDone()
                        dismiss()
                    } label: {
                        Text(AppLanguage.tr("Continue"))
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Color.cortexPurple, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .background(Color.cortexBlack)
            .task { await loadNotes() }
        }
    }

    private func loadNotes() async {
        var request = URLRequest(url: UpdateCenter.manifestURL)
        request.timeoutInterval = 8
        request.cachePolicy = .reloadIgnoringLocalCacheData
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let ios = root["ios"] as? [String: Any],
              let notes = ios["notes"] as? [String] else { return }
        let parsed = WhatsNew.items(fromNotes: notes)
        if !parsed.isEmpty {
            liveItems = parsed
            fromServer = true
        }
    }
}
