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
            ("gauge.with.dots.needle.33percent", "12.0.3 — deep performance cut",
             "The remaining lag sources are gone: the season overlay no longer runs expensive blur filters over the whole screen, decoration glow shadows were replaced with a single rasterised layer, avatars decode once instead of on every render, and catalog JSON now parses on a background thread. Scrolling and opening screens should feel instant on iPhone 15."),
            ("snowflake", "12.0.2 — no more freezes",
             "Opening your profile no longer hitches: animated GIF banners and avatars now decode on a background thread (with smart frame sampling), and poster downscaling also moved off the main thread. An iPhone 15 should feel instant everywhere."),
            ("wrench.fill", "12.0.1 — profile header layout fix",
             "The profile header no longer overlaps itself or clips the name and XP bar, and scrolling the profile is smooth again — the width guard now works by making every header row fit the screen instead of forcing the box."),
            ("bolt.fill", "12.0.0 — big speed overhaul",
             "The app is much faster now: the animated full-screen mesh background that redrew every screen at 12fps is static, season particles dropped from 60fps to 20fps, every decoration animation runs at half rate, and posters are decoded at their exact display size with a memory cache. Scrolling stays smooth everywhere."),
            ("chart.bar.fill", "Top 10 in Hungary — poster row",
             "Trending now fills a Netflix-style horizontal row with giant rank numbers and posters, right under the hero. Tap any card to open the title."),
            ("hand.thumbsup.fill", "Rate titles — meet your For You row",
             "Thumbs up, thumbs down or a heart on any title page now shapes recommendations. Your personal For You row scores every unwatched title against your taste and shows a match percentage on each poster."),
            ("arrow.down.to.line.circle.fill", "Smart Downloads",
             "Enable it in Downloads: when an episode finishes downloading, the next episode of the series starts automatically — binge offline without babysitting the queue."),
            ("tv.fill", "Continue Watching, rebuilt",
             "Your in-progress titles are now horizontal poster cards with a progress bar and a one-tap remove button, like on the big streaming apps."),
            ("rectangle.compress.vertical", "11.0.2 — profile header width fix",
             "The whole profile header is now hard-locked to the screen width — no element (GIF banner, XP bar or genre chips) can stretch it sideways anymore."),
            ("wrench.fill", "11.0.1 — GIF banner header fix",
             "Animated GIF profile banners no longer stretch the whole header wider than the screen — stat cards and the XP bar fit again on every banner."),
            ("sparkles", "11.0.0 PRISM is here — decorations, reborn",
             "The decoration art gets a complete quality overhaul: layered depth, real glow and organic motion in every banner and avatar style."),
            ("paintpalette.fill", "6 new premium banner styles",
             "Living nebula clouds, a meteor shower, a three-layer sakura storm, phoenix embers, crystal rain and moonlit clouds — 120 new banner decorations. Galaxy, starfield, aurora and nebula waves also gained glow, sparkle crosses and a second weaving layer."),
            ("circle.hexagongrid.fill", "6 new avatar styles",
             "Prism ring, planet orbit, phoenix wreath, frost crown, eclipse corona and aurora halo — 120 new avatar decorations in the credit shop. Your collection now spans 673 avatar and 364 banner pieces."),
            ("person.crop.circle.fill", "GIF banner fix",
             "Animated GIF profile banners no longer stretch the header apart — the stat cards and XP bar fit the screen again."),
            ("photo.on.rectangle.angled", "10.0.0 is here — banners & levels",
             "244 animated banner decorations, level-milestone rewards, a reworked XP profile bar, a refreshed boot screen and stronger offline downloads."),
            ("paintpalette.fill", "244 banner decorations",
             "A whole new decoration layer for your profile banner: starfields, sakura rain, embers, nebula waves, aurora curtains, galaxy spins and more — buy them with credits in Profile, or earn exclusive ones by levelling up."),
            ("star.fill", "Level milestone rewards",
             "At levels 3, 5, 8, 12, 16, 20, 25 and 30 a decoration joins your collection automatically. The profile header now shows your tier — Spark, Rising Star, Comet, Nova, Supernova, Legend — and how far you are to the next level."),
            ("arrow.down.circle.fill", "Offline downloads heal themselves",
             "If the app restarts mid-download, the queue now resumes the transfer on its own instead of marking it failed. Retries also run longer (7 attempts, jittered backoff) and orphaned partial files are cleaned up automatically."),
            ("play.circle.fill", "Boot screen, refreshed",
             "The launch animation gets a spinning ring, orbiting sparkles and the version number."),
            ("sparkles", "9.0.0 is here — the mega update",
             "312 new decorations, a grown-up hero banner, four new home shelves and a long list of fixes. This is the big one."),
            ("paintpalette.fill", "312 new decorations",
             "26 palettes times 12 styles: rings, twin rings, tick crowns, glows, halos, orbits, twinkles, drifts, glyphs, crystals and ribbons — common to legendary, in the credit shop and the avatar picker. Your collection counter now tops 550."),
            ("photo.on.rectangle.angled", "Hero banner grows up",
             "Long anime titles no longer get cut off: the banner typography auto-fits, and the art now carries episode count, genres, a HU SUB badge and a Continue chip when you have already started the show."),
            ("play.circle.fill", "WATCH NOW resumes",
             "The hero button opens the episode you left off at instead of always starting over from episode one."),
            ("hand.tap.fill", "Tappable hero dots",
             "Every slide dot on the home hero is a button now — jump straight to any spotlight title."),
            ("list.bullet", "Four new home shelves",
             "Hidden gems, Top rated, Movies and Short & sweet rows appear after your shelves, picked from trending, seasonal and Hungarian-subtitled titles."),
            ("rectangle.grid.2x2.fill", "More genre shortcuts",
             "Drama, Sci-Fi, Horror, Mystery, Thriller, Supernatural, Sports and Slice of Life join the home genre chips."),
            ("person.crop.circle.fill", "Profile stats fixed",
             "The watch-time stat cards no longer clip at the screen edge — values and labels shrink to fit every phone width."),
            ("leaf.fill", "Calmer seasonal effects",
             "Holiday particles sit at roughly half strength now: festive, not in the way."),
            ("tv.fill", "Live TV clock fix (7.0.1)",
             "If your phone clock is skewed, live TV still joins the broadcast at the live point instead of starting from the beginning."),
            ("clock.arrow.circlepath", "Live TV now starts at the live point (7.0.1)",
             "If your phone's clock is off, the TV player could start from the beginning — now it joins the broadcast from the server's position on web and iOS."),
            ("sparkles", "7.0.0 is here — cinematic home",
             "Poster-like hero with a glass info panel, a daily mix shelf, and Time Machine + Smart Queue tiles right on the home screen."),
            ("tv.fill", "Cinema-grade TV tab",
             "Guide rows now show live progress and remaining time, programme rows open the title page, and covers load for every show."),
            ("photo.on.rectangle.angled", "What's New, redesigned",
             "This sheet gets a poster header and glass cards that glide in — easier to skim after an update."),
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
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Előbb a beépített tartalék látszik, majd ha megérkezik a manifest, a
    /// kártyák a friss kiadási jegyzetekre váltanak.
    @State private var liveItems: [(symbol: String, title: String, detail: String)] = WhatsNew.items
    @State private var fromServer = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    posterHeader
                    VStack(alignment: .leading, spacing: 12) {
                        ForEach(Array(liveItems.enumerated()), id: \.offset) { index, item in
                            WhatsNewCard70(item: item, index: index, reduceMotion: reduceMotion)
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
                            .padding(.vertical, 14)
                            .background(LinearGradient(colors: [Color.cortexPurple, Color.cyan], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                            .foregroundStyle(.white)
                    }
                    .padding(.top, 4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
            }
            .background(Color.cortexBlack)
            .task { await loadNotes() }
        }
    }

    /// 7.0.0: poszter-fejléc — nagy, halvány verziószám-vízjel a gradiensen.
    private var posterHeader: some View {
        ZStack(alignment: .bottomLeading) {
            LinearGradient(colors: [Color.cortexPurple.opacity(0.85), Color.cortexPurple.opacity(0.35), Color.cortexBlack], startPoint: .topLeading, endPoint: .bottomTrailing)
            Text(WhatsNew.version)
                .font(.system(size: 96, weight: .black))
                .foregroundStyle(.white.opacity(0.14))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, alignment: .trailing)
                .padding(.trailing, 6)
                .padding(.bottom, 2)
            VStack(alignment: .leading, spacing: 6) {
                Text(AppLanguage.text(en: "Version \(WhatsNew.version)", hu: "\(WhatsNew.version) verzió"))
                    .font(.caption.bold())
                    .tracking(1.2)
                    .foregroundStyle(.white.opacity(0.85))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(.ultraThinMaterial, in: Capsule())
                Text(AppLanguage.tr("What's new"))
                    .font(.system(size: 32, weight: .black))
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
                Text(AppLanguage.text(en: "Everything that changed in this update, in one place.", hu: "Minden változás ebben a frissítésben, egy helyen."))
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.8))
            }
            .padding(18)
        }
        .frame(maxWidth: .infinity, minHeight: 168)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(.white.opacity(0.14), lineWidth: 1))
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

/// 7.0.0: üveghatású újdonság-kártya, finom lépcsőzetes belépő animációval.
private struct WhatsNewCard70: View {
    let item: (symbol: String, title: String, detail: String)
    let index: Int
    let reduceMotion: Bool
    @State private var shown = false

    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            Image(systemName: item.symbol)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(LinearGradient(colors: [Color.cortexPurple, Color.cyan], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title).font(.subheadline.bold())
                if !item.detail.isEmpty {
                    Text(item.detail).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(14)
        .background(LinearGradient(colors: [Color.white.opacity(0.08), Color.white.opacity(0.03)], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(.white.opacity(0.09), lineWidth: 1))
        .opacity(shown || reduceMotion ? 1 : 0)
        .offset(y: shown || reduceMotion ? 0 : 14)
        .onAppear {
            guard !reduceMotion else { shown = true; return }
            withAnimation(.spring(response: 0.5, dampingFraction: 0.85).delay(Double(index) * 0.06)) {
                shown = true
            }
        }
    }
}
