import SwiftUI

func watchlistAnime(_ row: [String:Any]) -> Anime? { var json = row;json["id"] = row["animeId"] ?? row["anilist_id"] ?? row["anime_id"];return Anime(json:json) }
struct NativeWatchlist: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @EnvironmentObject private var api: APIClient
    @EnvironmentObject private var catalog: CatalogModel
    @ObservedObject private var library = AnimeLibrary.shared
    @State private var items: [Anime] = []
    @State private var error: String?
    @State private var loading = false
    var body: some View { ScrollView { VStack(spacing:16) { if !api.signedIn { Text("Local watchlist · Sign in for account sync").font(.caption).foregroundStyle(.secondary) };if let error { NativeError(text:error) { Task { await load() } } };if loading { ProgressView() };AnimeGrid(items:items);if items.isEmpty && !loading { NativeEmpty(title:"Your watchlist is empty",detail:"Use + on an anime's detail page.",icon:"bookmark") } }.padding(16) }.background(Color.cortexBlack).navigationTitle("Watchlist").task { await load() }.refreshable { await load() } }
    private func load() async { loading = true;defer { loading = false };do { if api.signedIn { let row = try await api.json("/api/watchlist");items = (row["items"] as? [[String:Any]] ?? []).compactMap(watchlistAnime);library.mergeFavorites(Set(items.map(\.id))) } else { let known = catalog.titles+catalog.trending+catalog.seasonal+library.history.map(\.anime);var ids = Set<Int>();items = known.filter { library.favorites.contains($0.id) && ids.insert($0.id).inserted };for id in library.favorites where !ids.contains(id) { if let item = try? await catalog.detail(id) { items.append(item) } } };error = nil } catch { if !(error is CancellationError),!Task.isCancelled { self.error = error.localizedDescription } } }
}
struct NativeHistory: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @ObservedObject private var library = AnimeLibrary.shared
    var body: some View { List { if library.history.isEmpty { NativeEmpty(title:"No watch history yet",detail:"Episodes played in this app appear here.",icon:"clock") };ForEach(library.history) { record in NavigationLink { NativeDetail(seed:record.anime,resumeEpisode:record.episode) } label: { VStack(alignment:.leading,spacing:7) { Text(record.anime.title).font(.subheadline.bold());Text("Episode \(record.episode) · \(Int(record.seconds)/60) min · \(record.completed ? "Completed" : "In progress")").font(.caption).foregroundStyle(.secondary);if record.duration > 0 { ProgressView(value:min(1,record.seconds/record.duration)) } } }.swipeActions { Button("Remove",role:.destructive) { library.removeHistory([record.id]) } } } }.navigationTitle("Watch history") }
}
