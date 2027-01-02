import SwiftUI
import UIKit
import ImageIO

// MARK: - 12.0.0 "STREAMLINE"
// A nagy streaming appok (Netflix / Crunchyroll) legjobb funkciói a Cortex
// stílusában: Top 10 posztersor hatalmas rangszámokkal, hüvelykujj-értékelés
// (👎 👍 ❤️) + "Neked ajánljuk" találati százalékkal, vízszintes Folytatás
// kártyák, Smart Downloads — plusz a sebességjavítások tartószerkezetei
// (poszter-leskálázó cache).

// MARK: - Poszter-leskálázó cache (PERF: teljes felbontású dekódolás helyett)

final class ArtworkCache12 {
    static let shared = ArtworkCache12()
    private let cache: NSCache<NSString, UIImage> = {
        let c = NSCache<NSString, UIImage>()
        c.countLimit = 250
        c.totalCostLimit = 48 * 1024 * 1024
        return c
    }()

    func image(forKey key: NSString) -> UIImage? { cache.object(forKey: key) }

    func set(_ image: UIImage, forKey key: NSString) {
        let cost = Int(image.size.width * image.size.height * 4)
        cache.setObject(image, forKey: key, cost: max(1024, cost))
    }

    /// A képkocka méretének megfelelő felbontásúra kicsinyít (ImageIO thumbnail).
    static func downsampled(data: Data, maxPixel: Int) -> UIImage? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel,
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        return UIImage(cgImage: cg)
    }
}

// MARK: - Értékelés tároló (👎 -1, 👍 1, ❤️ 2)

@MainActor final class RatingStore12: ObservableObject {
    static let shared = RatingStore12()
    @Published private(set) var ratings: [Int: Int] = [:]
    private let key = "ratings12.v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let raw = try? JSONDecoder().decode([String: Int].self, from: data) {
            var dict: [Int: Int] = [:]
            for (k, v) in raw { if let id = Int(k) { dict[id] = v } }
            ratings = dict
        }
    }

    func rating(for id: Int) -> Int { ratings[id] ?? 0 }

    func set(_ value: Int, for id: Int) {
        if value == 0 { ratings.removeValue(forKey: id) } else { ratings[id] = value }
        var raw: [String: Int] = [:]
        for (k, v) in ratings { raw[String(k)] = v }
        if let data = try? JSONEncoder().encode(raw) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}

// MARK: - Értékelő sor a részletező oldalon

struct RatingRow12: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let anime: Anime
    @ObservedObject private var store = RatingStore12.shared

    private func thumbButton(icon: String, value: Int, active: Color, label: String) -> some View {
        let selected = store.rating(for: anime.id) == value
        return Button {
            store.set(selected ? 0 : value, for: anime.id)
        } label: {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(selected ? Color.black : Color.cortexText)
                .frame(width: 52, height: 44)
                .background(selected ? active : Color.cortexPanel, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(selected ? 0 : 0.10), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(AppLanguage.text(en: "Rate this title", hu: "Értékeld"))
                    .font(.system(size: 13, weight: .black))
                Text(AppLanguage.text(en: "Shapes your For You row", hu: "Formálja a Neked ajánljuk sort"))
                    .font(.system(size: 11))
                    .foregroundStyle(Color.cortexText.opacity(0.55))
            }
            Spacer()
            thumbButton(icon: "hand.thumbsdown.fill", value: -1, active: .gray, label: "Dislike")
            thumbButton(icon: "hand.thumbsup.fill", value: 1, active: .cyan, label: "Like")
            thumbButton(icon: "heart.fill", value: 2, active: .pink, label: "Love it")
        }
        .padding(.vertical, 2)
    }
}

// MARK: - Neked ajánljuk (For You) sor találati százalékkal

struct ForYouPick12: Identifiable {
    let anime: Anime
    let match: Int
    var id: Int { anime.id }
}

struct ForYouCard12: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let pick: ForYouPick12

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topLeading) {
                AnimeArtwork(url: pick.anime.cover)
                    .frame(width: 118, height: 168)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                Text("\(pick.match)%")
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(Color.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(LinearGradient(colors: [.cyan, .mint], startPoint: .leading, endPoint: .trailing), in: Capsule())
                    .padding(8)
            }
            Text(pick.anime.title)
                .font(.system(size: 12, weight: .bold))
                .lineLimit(2)
                .frame(width: 118, alignment: .leading)
            HStack(spacing: 4) {
                if let s = pick.anime.score {
                    Image(systemName: "star.fill").foregroundStyle(Color.yellow)
                    Text(String(format: "%.1f", s))
                }
            }
            .font(.caption2)
            .foregroundStyle(Color.cortexText.opacity(0.55))
        }
        .frame(width: 118)
    }
}

struct ForYouRow12: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var catalog: CatalogModel
    @ObservedObject private var library = AnimeLibrary.shared
    @ObservedObject private var ratings = RatingStore12.shared

    private var picks: [ForYouPick12] {
        var pool: [Anime] = []
        var seen = Set<Int>()
        for a in catalog.trending + catalog.seasonal + catalog.titles where seen.insert(a.id).inserted {
            pool.append(a)
        }
        var affinity: [String: Int] = [:]
        var signalCount = 0
        for a in pool {
            let r = ratings.rating(for: a.id)
            var weight = 0
            if r == 2 { weight = 3 } else if r == 1 { weight = 2 }
            if weight == 0 && library.favorites.contains(a.id) { weight = 2 }
            if weight > 0 {
                signalCount += 1
                for g in a.genres { affinity[g, default: 0] += weight }
            }
        }
        for rec in library.history where rec.completed {
            signalCount += 1
            for g in rec.anime.genres { affinity[g, default: 0] += 1 }
        }
        guard signalCount > 0, !affinity.isEmpty else { return [] }
        let disliked = Set(ratings.ratings.filter { $0.value < 0 }.map(\.key))
        let histIDs = Set(library.history.map(\.id))
        var scored: [(anime: Anime, score: Int, match: Int)] = []
        for a in pool {
            if disliked.contains(a.id) || histIDs.contains(a.id) || library.favorites.contains(a.id) { continue }
            var score = 0
            for g in a.genres { score += affinity[g] ?? 0 }
            guard score > 0 else { continue }
            let match = min(99, 74 + score * 2 + Int((a.score ?? 7.0) * 2))
            scored.append((anime: a, score: score, match: match))
        }
        scored.sort { $0.score > $1.score }
        return scored.prefix(12).map { ForYouPick12(anime: $0.anime, match: $0.match) }
    }

    var body: some View {
        let items = picks
        Group {
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 10) {
                        SectionHeading(title: AppLanguage.text(en: "For You", hu: "Neked ajánljuk"))
                        Pill(text: "\(items.count)")
                    }
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(items) { pick in
                                NavigationLink { NativeDetail(seed: pick.anime) } label: {
                                    ForYouCard12(pick: pick)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 2)
                    }
                }
            }
        }
    }
}

// MARK: - Top 10 kártya (Netflix-stílusú óriás rangszám + poszter)

struct Top10Card12: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let anime: Anime
    let rank: Int

    private var numberGradient: LinearGradient {
        if rank == 0 {
            return LinearGradient(colors: [.yellow, .orange], startPoint: .top, endPoint: .bottom)
        }
        if rank == 1 {
            return LinearGradient(colors: [Color.cortexPurple, .cyan], startPoint: .top, endPoint: .bottom)
        }
        return LinearGradient(colors: [Color.white.opacity(0.9), Color.cortexPurple], startPoint: .top, endPoint: .bottom)
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: -16) {
            Text("\(rank + 1)")
                .font(.system(size: rank < 9 ? 92 : 76, weight: .black, design: .rounded))
                .italic()
                .foregroundStyle(numberGradient)
                .shadow(color: Color.black.opacity(0.5), radius: 6, y: 3)
            AnimeArtwork(url: anime.cover)
                .frame(width: 104, height: 152)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.12), lineWidth: 1))
                .padding(.bottom, 8)
                .shadow(color: Color.black.opacity(0.45), radius: 8, y: 4)
        }
        .padding(.trailing, 16)
    }
}

// MARK: - Folytatás kártya (vízszintes sor, haladás + törlés)

struct ContinueCard12: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let record: WatchRecord
    @ObservedObject private var library = AnimeLibrary.shared

    private var fraction: Double {
        guard record.duration > 0 else { return record.completed ? 1 : 0 }
        return min(1, max(0, record.seconds / record.duration))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            ZStack(alignment: .topTrailing) {
                ZStack(alignment: .bottom) {
                    AnimeArtwork(url: record.anime.cover)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.black.opacity(0.5)).frame(height: 5)
                            Capsule()
                                .fill(LinearGradient(colors: [Color.cortexPurple, .cyan], startPoint: .leading, endPoint: .trailing))
                                .frame(width: max(6, geo.size.width * fraction), height: 5)
                        }
                    }
                    .frame(height: 5)
                    .padding(.horizontal, 8)
                    .padding(.bottom, 7)
                }
                .frame(width: 158, height: 98)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                Button {
                    library.removeHistory([record.id])
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10, weight: .black))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Color.black.opacity(0.55), in: Circle())
                }
                .buttonStyle(.plain)
                .padding(7)
                .accessibilityLabel("Remove from Continue Watching")
            }
            Text(record.anime.title)
                .font(.system(size: 12, weight: .bold))
                .lineLimit(2)
                .frame(width: 158, alignment: .leading)
            Text("E\(record.episode) · \(Int(record.seconds) / 60) \(AppLanguage.text(en: "min watched", hu: "perc nézve"))")
                .font(.caption2)
                .foregroundStyle(Color.cortexText.opacity(0.55))
        }
        .frame(width: 158)
    }
}

// MARK: - Smart Downloads (Netflix): kész epizód után a következő automatikusan indul

struct SmartDownloadsCard12: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @State private var on = UserDefaults.standard.bool(forKey: "downloads.smartNext12")

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "arrow.down.to.line.circle.fill")
                .font(.title2)
                .foregroundStyle(Color.cortexPurple)
            VStack(alignment: .leading, spacing: 4) {
                Text(AppLanguage.text(en: "Smart Downloads", hu: "Okos letöltések"))
                    .font(.system(size: 15, weight: .black))
                Text(AppLanguage.text(en: "When an episode finishes downloading, the next one starts automatically.", hu: "Ha egy epizód letöltése kész, a következő automatikusan indul — mint a Netflixen."))
                    .font(.system(size: 12))
                    .foregroundStyle(Color.cortexText.opacity(0.6))
            }
            Spacer()
            Toggle(AppLanguage.text(en: "Smart Downloads", hu: "Okos letöltések"), isOn: $on)
                .labelsHidden()
                .tint(Color.cortexPurple)
        }
        .padding(14)
        .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
        .onChange(of: on) { _, newValue in
            UserDefaults.standard.set(newValue, forKey: "downloads.smartNext12")
        }
    }
}

extension Downloads {
    @MainActor func maybeQueueNextEpisode12(_ item: DownloadItem) async {
        guard UserDefaults.standard.bool(forKey: "downloads.smartNext12") else { return }
        guard let anime = item.anime else { return }
        let language = item.language ?? "hun"
        let next = item.episode + 1
        guard next >= 1, next <= anime.episodeLimit(language: language) else { return }
        if items.contains(where: { $0.animeID == item.animeID && $0.episode == next && $0.state != "failed" }) { return }
        try? enqueue(anime: anime, episodes: [next], language: language)
    }
}
