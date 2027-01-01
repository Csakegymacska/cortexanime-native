import SwiftUI

// MARK: - 6.5.0 Community TV (élő adás az app natív lejátszójával)
//
// A webes CortexAnime TV (cortanime.eu/tv) élő műsorrendje: a szerver mondja meg,
// éppen mi megy és hol tart a sugárzás (startedAt + offset). Az app a saját
// lejátszóját (PlayerPresenter / NativePlayer) nyitja meg az élő pozícióval —
// minden néző ugyanott tart, mint a weben.

struct CortexTVItem: Decodable, Identifiable {
    let aid: Int
    let ep: Int
    let title: String
    let type: String?
    let isMovie: Bool?
    let dur: Double
    let cover: String?
    let startedAt: Double
    let endsAt: Double
    let offset: Double?
    var id: String { "\(aid).\(ep).\(Int(startedAt))" }

    // 6.5.2: a szerver az aid-et szövegként ("202079") vagy számként
    // (202079) is küldheti — mindkettőt elfogadjuk, hogy a TV fül
    // dekódolása ne törjön el a formátumtól.
    private enum CodingKeys: String, CodingKey { case aid, ep, title, type, isMovie, dur, cover, startedAt, endsAt, offset }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        if let n = try? c.decode(Int.self, forKey: .aid) { aid = n }
        else if let s = try? c.decode(String.self, forKey: .aid) { aid = Int(s) ?? 0 }
        else { aid = 0 }
        ep = (try? c.decode(Int.self, forKey: .ep)) ?? 1
        title = (try? c.decode(String.self, forKey: .title)) ?? ""
        type = try? c.decode(String.self, forKey: .type)
        isMovie = try? c.decode(Bool.self, forKey: .isMovie)
        dur = (try? c.decode(Double.self, forKey: .dur)) ?? 0
        cover = try? c.decode(String.self, forKey: .cover)
        startedAt = (try? c.decode(Double.self, forKey: .startedAt)) ?? 0
        endsAt = (try? c.decode(Double.self, forKey: .endsAt)) ?? 0
        offset = try? c.decode(Double.self, forKey: .offset)
    }
}

struct CortexTVNow: Decodable {
    let ok: Bool?
    let serverTime: Double?
    let now: CortexTVItem?
    let next: [CortexTVItem]?
}

struct CortexTVGuide: Decodable {
    let ok: Bool?
    let serverTime: Double?
    let now: CortexTVItem?
    let guide: [CortexTVItem]?
}

struct CortexTVAd: Decodable {
    let id: String?
    let title: String?
    let title_en: String?
    let url: String?
    let img: String?
    let active: Bool?
}

struct CortexTVAds: Decodable {
    let ads: [CortexTVAd]?
}

struct CortexTVLiveStamp: Codable {
    let aid: Int
    let ep: Int
    let startedAt: Double
    let endsAt: Double
}

/// 6.5.1: az épp sugárzott TV-műsor nyilvántartása, hogy az adott epizódot
/// máshonnan (részeglistáról, keresésből, folytatás-sorból) megnyitva is az
/// élő ponttól induljon a lejátszás, ne az elejétől. A TV fül és a katalógus-
/// betöltés frissíti; csak a szerver által éppen megadott időablakra érvényes.
enum CortexTVLiveStore {
    static let key = "tv.live.current.v1"

    static func save(_ item: CortexTVItem) {
        let stamp = CortexTVLiveStamp(aid: item.aid, ep: max(1, item.ep), startedAt: item.startedAt, endsAt: item.endsAt)
        if let data = try? JSONEncoder().encode(stamp) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    static func current() -> CortexTVLiveStamp? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(CortexTVLiveStamp.self, from: data)
    }

    static func liveOffset(aid: Int, episode: Int) -> Double? {
        guard let stamp = current(), stamp.aid == aid, stamp.ep == episode else { return nil }
        let now = Date().timeIntervalSince1970
        let start = stamp.startedAt / 1000
        let end = stamp.endsAt / 1000
        guard now >= start, now < end else { return nil }
        return now - start
    }

    @MainActor
    static func refresh(api: APIClient) async {
        guard let data = try? await api.data("/api/tv/now"),
              let decoded = try? JSONDecoder().decode(CortexTVNow.self, from: data),
              let now = decoded.now else { return }
        save(now)
    }
}

enum CortexTVRoute {
    /// Élő útvonal építése: a normál katalógus-feloldást használja (HU felirat,
    /// forrásfrissítés), de a kulcs és a cím a TV-műsoré, a lejátszó pedig az
    /// élő pozícióból indul. 6.5.4: élő szinkron, automatikus következő
    /// műsor (friss /api/tv/now alapján) és szponzor-reklámok a route-on.
    static let houseAds: [CortexTVAd] = [
        CortexTVAd(id: "house-plus", title: "CortexAnime Premium — támogasd az oldal működését!", title_en: "CortexAnime Premium — support the site's operation!", url: "https://cortanime.eu/plus", img: nil, active: true),
        CortexTVAd(id: "house-sponsor", title: "Hirdess a CortexAnime TV-n — szponzori lehetőségek a /sponsors oldalon!", title_en: "Advertise on CortexAnime TV — sponsorship options at /sponsors!", url: "https://cortanime.eu/sponsors", img: nil, active: true),
    ]

    @MainActor
    static func make(catalog: CatalogModel, api: APIClient, item: CortexTVItem, nextItem: CortexTVItem?, ads: [CortexTVAd]) async throws -> PlaybackRoute {
        let episode = max(1, item.ep)
        let anime = try await catalog.detail(item.aid)
        let info = try await catalog.resolve(anime, episode: episode, language: "hun")
        guard let url = info.playbackURL else { throw AppFailure.message(info.unavailableReason) }
        let key = "tv.\(item.aid).\(episode).\(Int(item.startedAt / 1000))"
        var route = PlaybackRoute(title: item.title, url: url, key: key, subtitleURL: info.subtitle(language: "hun")?.url)
        route.anime = anime
        route.episode = episode
        route.language = "hun"
        route.info = info
        route.episodeLabel = item.isMovie == true ? "CortexAnime TV · Movie" : "CortexAnime TV · Episode \(episode)"
        route.liveEndsAt = item.endsAt > 0 ? item.endsAt / 1000 : nil
        route.liveNextItem = nextItem
        route.liveIsMovie = item.isMovie == true
        route.adBreaks = ads
        let joinPos = item.offset.map { max(0, $0) } ?? max(0, Date().timeIntervalSince1970 - item.startedAt / 1000)
        route.startPosition = joinPos
        route.liveAnchorUptime = ProcessInfo.processInfo.systemUptime
        route.liveStartedAt = item.startedAt / 1000
        if route.subtitleURL == nil { route.subtitleMessage = "Selected subtitles unavailable. Choose another track in player options." }
        route.reload = { try await make(catalog: catalog, api: api, item: item, nextItem: nextItem, ads: ads) }
        route.next = {
            let fresh = try JSONDecoder().decode(CortexTVNow.self, from: try await api.data("/api/tv/now"))
            var successor = fresh.next?.first
            if successor == nil, let fnow = fresh.now, fnow.startedAt != item.startedAt { successor = fnow }
            guard let succ = successor else { throw AppFailure.message("No next programme available.") }
            let succNext: CortexTVItem?
            if let firstNext = fresh.next?.first, succ.id == firstNext.id {
                succNext = (fresh.next ?? []).dropFirst().first
            } else {
                succNext = fresh.next?.first
            }
            return try await make(catalog: catalog, api: api, item: succ, nextItem: succNext, ads: ads)
        }
        return route
    }
}

struct NativeTV: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var catalog: CatalogModel
    @EnvironmentObject private var api: APIClient
    @State private var payload: CortexTVNow?
    @State private var guide: [CortexTVItem] = []
    @State private var route: PlaybackRoute?
    @State private var loading = true
    @State private var opening = false
    @State private var error: String?
    @State private var playError: String?
    @State private var needsLogin = false
    @State private var tick = Date()
    /// 7.0.1: szerver-offset horgony a fül haladás-kijelzéséhez is.
    @State private var tvAnchorOffset: Double = 0
    @State private var tvAnchorUptime: Double = 0
    @State private var tvAnchorStartedAt: Double = 0

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "hu_HU")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                header
                if loading && payload == nil {
                    ProgressView(AppLanguage.text(en: "Loading programme…", hu: "Műsor betöltése…"))
                        .frame(maxWidth: .infinity, minHeight: 180)
                } else if payload?.now == nil {
                    NativeError(text: errorText) { Task { await load() } }
                } else if let item = payload?.now {
                    nowCard(item)
                    if let nx = imminentNext() { nextBanner(nx) }
                    if let next = payload?.next, !next.isEmpty { upNext(next) }
                }
                if !guide.isEmpty { guideSection }
            }
            .padding(16)
            .padding(.bottom, 20)
        }
        .background(Color.cortexBlack)
        .navigationTitle("TV")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(Color.cortexBlack, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .refreshable { await load() }
        .task {
            tick = Date()
            await load()
            var count = 0
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if Task.isCancelled { break }
                tick = Date()
                count += 1
                if count >= 30 {
                    count = 0
                    await load(quiet: true)
                }
            }
        }
        .handOffPlayerRoute($route)
        .accessibilityIdentifier("tv.root")
    }

    private var errorText: String {
        if needsLogin {
            return AppLanguage.text(
                en: "Sign in with Discord to watch CortexAnime TV live.",
                hu: "Jelentkezz be Discorddal a CortexAnime TV élő nézéséhez."
            )
        }
        return error ?? "TV unavailable."
    }

    private var header: some View {
        HStack(spacing: 12) {
            HStack(spacing: 6) {
                Circle()
                    .fill(Color.white)
                    .frame(width: 7, height: 7)
                    .opacity(Int(tick.timeIntervalSince1970) % 2 == 0 ? 1 : 0.35)
                Text("LIVE")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(Color.red, in: Capsule())
            VStack(alignment: .leading, spacing: 2) {
                Text("CortexAnime TV")
                    .font(.system(size: 20, weight: .black))
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(AppLanguage.text(en: "24/7 community live broadcast", hu: "24/7 közösségi élő adás"))
                    .font(.caption)
                    .lineLimit(1)
                    .foregroundStyle(Color.cortexText.opacity(0.55))
            }
            Spacer()
        }
    }

    private func nowCard(_ item: CortexTVItem) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 14) {
                AnimeArtwork(url: coverURL(item))
                    .frame(width: 76, height: 112)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                VStack(alignment: .leading, spacing: 6) {
                    SectionHeading(title: AppLanguage.text(en: "Now Playing", hu: "Most megy"))
                    Text(item.title)
                        .font(.system(size: 17, weight: .black))
                        .lineLimit(3)
                    Text("\(clock(item.startedAt)) – \(clock(item.endsAt))")
                        .font(.caption)
                        .foregroundStyle(Color.cortexText.opacity(0.55))
                    Text(kindLabel(item))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.cortexPurple)
                }
            }
            progressBar(item)
            HStack(spacing: 8) {
                Text(remainingText(item))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color.cortexText.opacity(0.7))
                Spacer()
                Text("\(Int(progressFraction(item) * 100))%")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.cortexPurple)
            }
            PrimaryButton(title: opening
                ? AppLanguage.text(en: "Finding source…", hu: "Forrás keresése…")
                : AppLanguage.text(en: "Watch live", hu: "Élő nézése")) { play(item) }
                .disabled(opening)
            if let playError {
                Text(playError)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .padding(16)
        .background(LinearGradient(colors: [Color.cortexPanel, Color.cortexPanel.opacity(0.65)], startPoint: .top, endPoint: .bottom), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.cortexPurple.opacity(0.35)))
        .accessibilityIdentifier("tv.nowCard")
    }

    /// 6.5.3: tájékoztató kártya a következő műsorról az élő adás utolsó
    /// 5 percében. A TV szinkronizált élő adás, ezért nincs Play gomb:
    /// a következő műsor a menetrend szerinti időben indul mindenkinek.
    private func nextBanner(_ item: CortexTVItem) -> some View {
        HStack(spacing: 12) {
            AnimeArtwork(url: coverURL(item))
                .frame(width: 46, height: 66)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 3) {
                Text(AppLanguage.text(en: "Up Next · starts \(clock(item.startedAt))", hu: "Következik · \(clock(item.startedAt)) indul"))
                    .font(.caption2.weight(.black))
                    .foregroundStyle(Color.cortexPurple)
                    .lineLimit(1)
                Text(item.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(2)
                Text(kindLabel(item))
                    .font(.caption)
                    .foregroundStyle(Color.cortexText.opacity(0.55))
                    .lineLimit(1)
                Text(nextCountdownText(item))
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Color.cortexPurple)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
        }
        .padding(12)
        .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.cortexPurple.opacity(0.35)))
        .accessibilityIdentifier("tv.nextBanner")
    }

    private func imminentNext() -> CortexTVItem? {
        guard let now = payload?.now, let first = payload?.next?.first else { return nil }
        let remaining = now.endsAt / 1000 - tick.timeIntervalSince1970
        return (remaining <= 300 && remaining > 0) ? first : nil
    }

    private func progressBar(_ item: CortexTVItem) -> some View {
        let fraction = progressFraction(item)
        return GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.12))
                Capsule()
                    .fill(LinearGradient(colors: [Color.cortexPurple, Color.cyan], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geometry.size.width * fraction)
            }
        }
        .frame(height: 5)
    }

    private func upNext(_ items: [CortexTVItem]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeading(title: AppLanguage.text(en: "Up Next", hu: "Következik"))
            ForEach(items) { item in
                NavigationLink { NativeLinkedDetail(id: item.aid) } label: {
                    itemRow(item, live: false)
                }.buttonStyle(.plain)
            }
        }
    }

    private var guideSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                SectionHeading(title: AppLanguage.text(en: "Programme guide", hu: "Műsorújság"))
                Spacer()
                Pill(text: "\(guide.count)")
            }
            ForEach(guide) { item in
                NavigationLink { NativeLinkedDetail(id: item.aid) } label: {
                    itemRow(item, live: item.id == payload?.now?.id)
                }.buttonStyle(.plain)
            }
        }
    }

    private func itemRow(_ item: CortexTVItem, live: Bool) -> some View {
        HStack(spacing: 12) {
            AnimeArtwork(url: coverURL(item))
                .frame(width: 44, height: 64)
                .clipShape(RoundedRectangle(cornerRadius: 9))
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.subheadline.weight(.bold))
                    .lineLimit(2)
                Text("\(clock(item.startedAt)) – \(clock(item.endsAt)) · \(kindLabel(item))")
                    .font(.caption)
                    .foregroundStyle(Color.cortexText.opacity(0.55))
                    .lineLimit(1)
                if live {
                    progressBar(item)
                    Text(remainingText(item))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Color.cortexPurple)
                        .lineLimit(1)
                }
            }
            Spacer()
            if live {
                Text("LIVE")
                    .font(.system(size: 10, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.red, in: Capsule())
            }
        }
        .padding(12)
        .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(live ? Color.red.opacity(0.5) : .clear, lineWidth: 1))
    }

    private func load(quiet: Bool = false) async {
        if !quiet { loading = true }
        defer { loading = false }
        do {
            let nowData = try await api.data("/api/tv/now")
            try Task.checkCancellation()
            payload = try JSONDecoder().decode(CortexTVNow.self, from: nowData)
            error = nil
            needsLogin = false
            if let current = payload?.now {
                CortexTVLiveStore.save(current)
                tvAnchorOffset = current.offset ?? max(0, Date().timeIntervalSince1970 - current.startedAt / 1000)
                tvAnchorUptime = ProcessInfo.processInfo.systemUptime
                tvAnchorStartedAt = current.startedAt
            }
            if let guideData = try? await api.data("/api/tv/epg"),
               let decodedGuide = try? JSONDecoder().decode(CortexTVGuide.self, from: guideData) {
                guide = decodedGuide.guide ?? []
            }
        } catch is CancellationError {
        } catch {
            if !Task.isCancelled {
                needsLogin = (error as? HTTPStatusFailure)?.status == 401
                if payload == nil { self.error = error.localizedDescription }
            }
        }
    }

    private func fetchTVAds() async -> [CortexTVAd] {
        if let data = try? await api.data("/api/tv/ads"),
           let decoded = try? JSONDecoder().decode(CortexTVAds.self, from: data),
           let list = decoded.ads, !list.isEmpty {
            return list
        }
        return CortexTVRoute.houseAds
    }

    private func play(_ item: CortexTVItem) {
        opening = true
        playError = nil
        Task {
            defer { opening = false }
            do {
                let ads = await fetchTVAds()
                route = try await CortexTVRoute.make(catalog: catalog, api: api, item: item, nextItem: payload?.next?.first, ads: ads)
            } catch is CancellationError {
            } catch {
                if !Task.isCancelled { playError = error.localizedDescription }
            }
        }
    }

    private func coverURL(_ item: CortexTVItem) -> URL? {
        guard let cover = item.cover, !cover.isEmpty else { return nil }
        return URL(string: cover)
    }

    private func clock(_ ms: Double) -> String {
        Self.timeFormatter.string(from: Date(timeIntervalSince1970: ms / 1000))
    }

    private func kindLabel(_ item: CortexTVItem) -> String {
        if item.isMovie == true {
            return AppLanguage.text(en: "Movie", hu: "Film")
        }
        return AppLanguage.text(en: "Episode \(item.ep)", hu: "Epizód \(item.ep)")
    }

    /// 7.0.0: „x perc múlva indul" visszaszámláló a következő műsorhoz.
    private func nextCountdownText(_ item: CortexTVItem) -> String {
        let seconds = max(0, Int(item.startedAt / 1000 - tick.timeIntervalSince1970))
        if seconds < 60 { return AppLanguage.text(en: "Starts in under a minute", hu: "Egy percen belül indul") }
        let mins = seconds / 60
        if mins < 60 { return AppLanguage.text(en: "Starts in \(mins) min", hu: "\(mins) perc múlva indul") }
        let hours = mins / 60
        return AppLanguage.text(en: "Starts in \(hours) h \(mins % 60) min", hu: "\(hours) óra \(mins % 60) perc múlva indul")
    }

    private func progressFraction(_ item: CortexTVItem) -> CGFloat {
        guard item.dur > 0 else { return 0 }
        let elapsed = (item.startedAt == tvAnchorStartedAt && tvAnchorUptime > 0)
            ? tvAnchorOffset + max(0, ProcessInfo.processInfo.systemUptime - tvAnchorUptime)
            : tick.timeIntervalSince1970 - item.startedAt / 1000
        return CGFloat(min(1, max(0, elapsed / item.dur)))
    }

    private func remainingText(_ item: CortexTVItem) -> String {
        let elapsedNow = (item.startedAt == tvAnchorStartedAt && tvAnchorUptime > 0)
            ? tvAnchorOffset + max(0, ProcessInfo.processInfo.systemUptime - tvAnchorUptime)
            : tick.timeIntervalSince1970 - item.startedAt / 1000
        let seconds = max(0, Int(item.dur - elapsedNow))
        let hours = seconds / 3600
        let minutes = (seconds % 3600) / 60
        let secs = seconds % 60
        let value = hours > 0
            ? String(format: "%d:%02d:%02d", hours, minutes, secs)
            : String(format: "%02d:%02d", minutes, secs)
        return AppLanguage.text(en: "Remaining: ", hu: "Hátra: ") + value
    }
}
