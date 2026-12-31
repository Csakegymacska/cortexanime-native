import SwiftUI

struct AiringEntry: Identifiable { let anime: Anime;let episode: Int;let date: Date;var id: String { "\(anime.id).\(episode)" }
    init?(_ row: [String:Any]) { guard let media = row["media"] as? [String:Any],let anime = Anime(json:media),anime.status != "FINISHED",let episode = row["episode"] as? Int,let time = (row["airingAt"] as? NSNumber)?.doubleValue,time >= Date().timeIntervalSince1970-1800 else { return nil };self.anime = anime;self.episode = episode;date = Date(timeIntervalSince1970:time) }
}
struct NativeSchedule: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var api: APIClient
    @State private var entries: [AiringEntry] = []
    @State private var error: String?
    @State private var loading = false
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { timeline in
            content(now: timeline.date)
        }
        .background(Color.cortexBlack.ignoresSafeArea())
        .navigationTitle("Release schedule")
        .navigationBarTitleDisplayMode(.inline)
        .task { await load() }
        .refreshable { await load() }
    }
    @ViewBuilder private func content(now: Date) -> some View {
        ScrollView {
            LazyVStack(spacing: 14) {
                infoCard
                if loading && entries.isEmpty { loadingCard }
                if let error { NativeError(text:error) { Task { await load() } } }
                if let first = entries.first { heroCard(first, now: now) }
                if entries.count > 1 { Text("\(entries.count) upcoming episodes this week").font(.caption2.bold()).tracking(1).foregroundStyle(Color.cortexText.opacity(0.45)).frame(maxWidth:.infinity, alignment:.leading).padding(.top, 2) }
                ForEach(grouped, id: \.key) { group in
                    sectionHeader(day: group.key)
                    ForEach(group.elements) { entry in rowCard(entry, now: now) }
                }
                if entries.isEmpty && !loading && error == nil { NativeEmpty(title:"No upcoming episodes returned",icon:"calendar") }
            }
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
        }
    }
    // MARK: adat (érintetlen)
    private func load() async { loading = true;defer { loading = false };do { var rows: [[String:Any]] = [];if let cache = try? await api.json("/api/al-cache",query:["op":"airing","q":"week"]) { rows = (((cache["data"] as? [String:Any])?["Page"] as? [String:Any])?["airingSchedules"] as? [[String:Any]]) ?? [] };var parsed = rows.compactMap(AiringEntry.init);if parsed.isEmpty { let now = Int(Date().timeIntervalSince1970);let data = try await api.graph("query($gt:Int,$lt:Int){Page(page:1,perPage:50){airingSchedules(airingAt_greater:$gt,airingAt_lesser:$lt,sort:TIME){episode airingAt media{\(CatalogModel.fields)}}}}",variables:["gt":now-1800,"lt":now+7*86400]);rows = (data["Page"] as? [String:Any])?["airingSchedules"] as? [[String:Any]] ?? [];parsed = rows.compactMap(AiringEntry.init) };entries = parsed.sorted { $0.date<$1.date };error = nil } catch { if !(error is CancellationError),!Task.isCancelled { self.error = error.localizedDescription } } }
    private var grouped: [(key: Date, elements: [AiringEntry])] {
        let cal = Calendar.current
        var order: [Date] = [];var buckets: [Date: [AiringEntry]] = [:]
        for e in entries.dropFirst() {
            let day = cal.startOfDay(for: e.date)
            if buckets[day] == nil { order.append(day) }
            buckets[day, default: []].append(e)
        }
        return order.map { ($0, buckets[$0] ?? []) }
    }
    // MARK: segédek
    private func countdown(_ target: Date, now: Date) -> String? {
        let dt = target.timeIntervalSince(now)
        guard dt > 0 else { return nil }
        let h = Int(dt) / 3600, m = (Int(dt) % 3600) / 60, s = Int(dt) % 60
        if h >= 48 { return nil }
        if h >= 24 { return String(format:"%dd %dh", h/24, h%24) }
        if h >= 1 { return String(format:"%dh %02dm", h, m) }
        return String(format:"%dm %02ds", m, s)
    }
    private func heroCountdown(_ target: Date, now: Date) -> String {
        let dt = target.timeIntervalSince(now)
        if dt <= 0 { return "AIRING NOW" }
        let d = Int(dt) / 86400, h = (Int(dt) % 86400) / 3600, m = (Int(dt) % 3600) / 60, s = Int(dt) % 60
        if d > 0 { return String(format:"%dd %dh %02dm", d, h, m) }
        if h > 0 { return String(format:"%dh %02dm %02ds", h, m, s) }
        return String(format:"%dm %02ds", m, s)
    }
    private func dayLabel(_ day: Date) -> String {
        let cal = Calendar.current
        let datePart = day.formatted(.dateTime.month(.abbreviated).day()).uppercased()
        if cal.isDateInToday(day) { return "TODAY · " + datePart }
        if cal.isDateInTomorrow(day) { return "TOMORROW · " + datePart }
        return day.formatted(.dateTime.weekday(.abbreviated)).uppercased() + " · " + datePart
    }
    private func chip(_ text: String, fg: Color, bg: Color) -> some View {
        Text(text).font(.system(size: 11, weight: .heavy)).monospacedDigit().padding(.horizontal, 8).padding(.vertical, 4).foregroundStyle(fg).background(bg, in: Capsule())
    }
    // MARK: kártyák
    private var infoCard: some View {
        HStack(spacing: 10) {
            Image(systemName: "info.circle.fill").font(.body).foregroundStyle(Color.cortexPurple)
            Text("Upcoming episodes in your device's local time. Airing dates do not guarantee a playable stream or subtitle availability.").font(.caption2).foregroundStyle(Color.cortexText.opacity(0.65))
        }.padding(12).frame(maxWidth:.infinity, alignment:.leading)
        .background(Color.cortexPanel.opacity(0.6), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.white.opacity(0.05), lineWidth: 1))
    }
    private var loadingCard: some View {
        VStack(spacing: 12) {
            ProgressView().tint(Color.cortexPurple)
            Text("Loading schedule…").font(.caption).foregroundStyle(.secondary)
        }.frame(maxWidth:.infinity).padding(36)
        .background(Color.cortexPanel.opacity(0.6), in: RoundedRectangle(cornerRadius: 18))
    }
    private func heroCard(_ entry: AiringEntry, now: Date) -> some View {
        NavigationLink { NativeDetail(seed:entry.anime) } label: {
            ZStack(alignment: .bottomLeading) {
                AnimeArtwork(url: entry.anime.banner ?? entry.anime.cover)
                    .frame(height: 200).frame(maxWidth: .infinity)
                    .blur(radius: 16).scaleEffect(1.35)
                    .overlay(LinearGradient(colors: [.black.opacity(0.4), .black.opacity(0.86)], startPoint: .top, endPoint: .bottom))
                HStack(spacing: 14) {
                    AnimeArtwork(url: entry.anime.cover).frame(width: 66, height: 94).clipShape(RoundedRectangle(cornerRadius: 14)).shadow(color: .black.opacity(0.5), radius: 8, y: 4)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("NEXT EPISODE").font(.system(size: 10, weight: .black)).tracking(2).foregroundStyle(Color.cortexPurple)
                        Text(entry.anime.title).font(.headline).lineLimit(2).foregroundStyle(.white)
                        HStack(spacing: 6) {
                            chip("EP \(entry.episode)", fg: .white, bg: Color.cortexPurple)
                            if entry.anime.hasHungarian { chip("HU", fg: .cyan, bg: .cyan.opacity(0.16)) }
                        }
                        Text(heroCountdown(entry.date, now: now)).font(.system(size: 24, weight: .heavy, design: .rounded)).monospacedDigit().foregroundStyle(heroCountdown(entry.date, now: now) == "AIRING NOW" ? Color.green : .white)
                        Text("Airs " + entry.date.formatted(date: .abbreviated, time: .shortened)).font(.caption2).foregroundStyle(.white.opacity(0.6))
                    }
                    Spacer(minLength: 0)
                }.padding(14)
            }
            .clipShape(RoundedRectangle(cornerRadius: 22))
            .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(LinearGradient(colors: [Color.cortexPurple.opacity(0.9), Color.cortexPurple.opacity(0.12)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5))
            .shadow(color: Color.cortexPurple.opacity(0.22), radius: 16, y: 6)
        }.buttonStyle(.plain)
    }
    private func sectionHeader(day: Date) -> some View {
        HStack(spacing: 10) {
            Text(dayLabel(day)).font(.caption.bold()).tracking(1).foregroundStyle(Color.cortexPurple)
            Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1)
        }.padding(.top, 6)
    }
    private func rowCard(_ entry: AiringEntry, now: Date) -> some View {
        NavigationLink { NativeDetail(seed:entry.anime) } label: { rowLabel(entry, now: now) }.buttonStyle(.plain)
    }
    private func rowLabel(_ entry: AiringEntry, now: Date) -> some View {
        let blink = Calendar.current.component(.second, from: now)
        return HStack(spacing: 12) {
            AnimeArtwork(url: entry.anime.cover).frame(width: 52, height: 74).clipShape(RoundedRectangle(cornerRadius: 12)).shadow(color: .black.opacity(0.4), radius: 6, y: 3)
            VStack(alignment: .leading, spacing: 6) {
                Text(entry.anime.title).font(.subheadline.bold()).foregroundStyle(Color.cortexText).lineLimit(2)
                HStack(spacing: 6) {
                    chip("EP \(entry.episode)", fg: Color.cortexPurple, bg: Color.cortexPurple.opacity(0.18))
                    if entry.anime.hasHungarian { chip("HU", fg: .cyan, bg: .cyan.opacity(0.16)) }
                    Text(entry.date.formatted(date: .omitted, time: .shortened)).font(.system(size: 11, weight: .bold)).monospacedDigit().foregroundStyle(Color.cortexText.opacity(0.5))
                }
            }
            Spacer(minLength: 8)
            VStack(spacing: 5) {
                if now >= entry.date {
                    HStack(spacing: 5) {
                        Circle().fill(Color.green).frame(width: 6, height: 6).opacity(blink % 2 == 0 ? 1 : 0.3)
                        Text("AIRING").font(.system(size: 10, weight: .black)).foregroundStyle(.green)
                    }.padding(.horizontal, 8).padding(.vertical, 4).background(Color.green.opacity(0.14), in: Capsule())
                } else if let cd = countdown(entry.date, now: now) {
                    chip("in " + cd, fg: Color.cortexPurple, bg: Color.cortexPurple.opacity(0.15))
                } else {
                    Text(entry.date.formatted(.dateTime.weekday(.abbreviated).hour().minute())).font(.system(size: 11, weight: .bold)).monospacedDigit().foregroundStyle(Color.cortexText.opacity(0.5))
                }
                Image(systemName: "chevron.right").font(.caption2.bold()).foregroundStyle(Color.cortexText.opacity(0.3))
            }
        }.padding(12)
        .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(Color.white.opacity(0.06), lineWidth: 1))
    }
}
