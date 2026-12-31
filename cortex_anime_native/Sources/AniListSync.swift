import SwiftUI
import AuthenticationServices

// MARK: - 3.0.0 AniList two-way sync

/// Fire-and-forget progress push: called when an episode finishes so the watched
/// episode lands on the linked AniList list. The worker no-ops safely when the
/// account has no AniList token or auto-sync is off.
enum AniListBridge {
    static func push(animeID: Int, episode: Int) {
        guard animeID > 0, episode > 0 else { return }
        Task { @MainActor in
            _ = try? await APIClient.shared?.json("/api/anilist/progress", method: "POST", body: ["animeId": animeID, "episode": episode])
        }
    }
}

/// Anchor for ASWebAuthenticationSession (needs any window).
final class DeviceFlowAnchor: NSObject, ASWebAuthenticationPresentationContextProviding {
    static let shared = DeviceFlowAnchor()
    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first { $0.isKeyWindow } ?? ASPresentationAnchor()
    }
}

@MainActor final class AniListSyncModel: ObservableObject {
    @Published var linked = false
    @Published var name = ""
    @Published var avatar = ""
    @Published var anilistID = 0
    @Published var hasToken = false
    @Published var autosync = true
    @Published var lastSync: Date?
    @Published var busy = false
    @Published var linking = false
    @Published var linkingStage = ""
    @Published var message: String?
    @Published var error: String?

    private let loginURL = "https://cortanime.eu/api/auth/anilist/login?device="
    private let callbackScheme = "cortexanime-native-port"

    func load() async {
        do {
            let r = try await APIClient.shared?.json("/api/anilist/state")
            linked = (r?["linked"] as? Bool) ?? false
            name = (r?["name"] as? String) ?? ""
            avatar = (r?["avatar"] as? String) ?? ""
            anilistID = (r?["id"] as? Int) ?? 0
            hasToken = (r?["hasToken"] as? Bool) ?? false
            autosync = (r?["autosync"] as? Bool) ?? true
            if let ts = r?["lastSync"] as? Double, ts > 0 { lastSync = Date(timeIntervalSince1970: ts) } else { lastSync = nil }
            error = nil
        } catch {
            if !(error is CancellationError) { self.error = error.localizedDescription }
        }
    }

    /// OAuth device-flow: opens AniList sign-in in a system sheet, the web side stores
    /// the token under a one-time code, the app polls and binds it to THIS account.
    func startDeviceFlow() async {
        linking = true
        linkingStage = AppLanguage.text(en: "Opening AniList sign-in…", hu: "AniList-bejelentkezés megnyitása…")
        error = nil
        defer { linking = false }
        let allowed = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
        let code = String((0..<8).map { _ in allowed.randomElement()! })
        guard let url = URL(string: loginURL + code) else { error = "Bad sign-in URL"; return }
        let outcome: Result<URL, Error> = await withCheckedContinuation { cont in
            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: callbackScheme) { callback, err in
                if let callback { cont.resume(returning: .success(callback)) }
                else { cont.resume(returning: .failure(err ?? AppFailure.message("Sign-in cancelled"))) }
            }
            session.presentationContextProvider = DeviceFlowAnchor.shared
            session.start()
        }
        guard case .success = outcome else {
            error = AppLanguage.text(en: "Sign-in cancelled.", hu: "A bejelentkezés megszakítva.")
            return
        }
        linkingStage = AppLanguage.text(en: "Finishing connection…", hu: "Kapcsolat befejezése…")
        for _ in 0..<45 {
            try? await Task.sleep(for: .milliseconds(2000))
            do {
                let r = try await APIClient.shared?.json("/api/anilist/device-poll", method: "POST", body: ["code": code])
                if let r, (r["ok"] as? Bool) == true {
                    await load()
                    message = AppLanguage.text(en: "AniList connected\(name.isEmpty ? "" : ": " + name).",
                                               hu: "AniList összekötve\(name.isEmpty ? "" : ": " + name).")
                    return
                }
            } catch { break }
        }
        error = AppLanguage.text(en: "The sign-in did not finish in time — try again.",
                                 hu: "A bejelentkezés nem fejeződött be időben — próbáld újra.")
    }

    /// Pulls the whole AniList list into the CortexAnime watchlist (server-side import).
    func importList() async {
        busy = true
        defer { busy = false }
        do {
            let r = try await APIClient.shared?.json("/api/anilist/sync", method: "POST", body: [:])
            let imported = (r?["imported"] as? Int) ?? 0
            await load()
            message = imported > 0
                ? AppLanguage.text(en: "\(imported) items imported from AniList.", hu: "\(imported) elem átmásolva az AniList-listádról.")
                : AppLanguage.text(en: "Nothing to import yet.", hu: "Még nincs mit importálni.")
            error = nil
        } catch {
            if !(error is CancellationError) { self.error = error.localizedDescription }
        }
    }

    func setAutosync(_ on: Bool) async {
        do {
            _ = try await APIClient.shared?.json("/api/anilist/autosync", method: "POST", body: ["on": on])
            autosync = on
        } catch {
            if !(error is CancellationError) { self.error = error.localizedDescription }
        }
    }

    func unlink() async {
        busy = true
        defer { busy = false }
        do {
            _ = try await APIClient.shared?.json("/api/anilist/unlink", method: "POST")
            await load()
            message = AppLanguage.text(en: "AniList unlinked.", hu: "AniList szétkapcsolva.")
            error = nil
        } catch {
            if !(error is CancellationError) { self.error = error.localizedDescription }
        }
    }
}

/// AniList sync 2.0 — real account connection with device-flow OAuth, list import,
/// auto progress push and status. Same Form design language as the old page.
struct NativeAniList: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @StateObject private var model = AniListSyncModel()
    @EnvironmentObject private var api: APIClient

    var body: some View {
        Form {
            accountSection
            syncSection
            if let message = model.message { Section { Text(message).font(.footnote).foregroundStyle(.green) } }
            if let error = model.error { Section { ErrorNotice(text: error) } }
        }
        .navigationTitle("AniList sync")
        .task { await model.load() }
    }

    @ViewBuilder private var accountSection: some View {
        Section(AppLanguage.text(en: "AniList account", hu: "AniList-fiók")) {
            if model.linked {
                HStack(spacing: 12) {
                    if let url = URL(string: model.avatar), !model.avatar.isEmpty {
                        AsyncImage(url: url) { image in image.resizable().scaledToFill() } placeholder: {
                            Image(systemName: "person.circle.fill").foregroundStyle(.secondary)
                        }
                        .frame(width: 44, height: 44).clipShape(Circle())
                    } else {
                        Image(systemName: "person.circle.fill").font(.system(size: 40)).foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        Text(model.name.isEmpty ? "AniList" : model.name).font(.headline)
                        HStack(spacing: 5) {
                            Circle().fill(model.hasToken ? Color.green : Color.orange).frame(width: 8, height: 8)
                            Text(model.hasToken
                                 ? AppLanguage.text(en: "Connected · two-way sync ready", hu: "Összekötve · kétirányú szinkron kész")
                                 : AppLanguage.text(en: "Linked without sign-in — renew to sync", hu: "Bejelentkezés nélkül linkelve — megújítás kell"))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                }
                if !model.hasToken {
                    Button(AppLanguage.text(en: "Renew sign-in", hu: "Bejelentkezés megújítása")) { Task { await model.startDeviceFlow() } }
                        .disabled(model.linking)
                }
                if model.anilistID > 0, let link = URL(string: "https://anilist.co/user/\(model.anilistID)") {
                    Link(destination: link) {
                        Label(AppLanguage.text(en: "Open AniList profile", hu: "AniList-profil megnyitása"), systemImage: "arrow.up.right.square")
                            .font(.footnote)
                    }
                }
            } else {
                Text(AppLanguage.text(en: "Connect your AniList account: what you watch here updates your AniList list automatically, and your AniList list can be imported with one tap.",
                                      hu: "Kapcsold össze az AniList-fiókod: amit itt nézel, automatikusan az AniList-listádra kerül, és a listád egy koppintással behozható."))
                    .font(.footnote).foregroundStyle(.secondary)
                Button {
                    Task { await model.startDeviceFlow() }
                } label: {
                    HStack {
                        if model.linking { ProgressView().controlSize(.small) }
                        Text(model.linking
                             ? (model.linkingStage.isEmpty ? AppLanguage.text(en: "Connecting…", hu: "Kapcsolódás…") : model.linkingStage)
                             : AppLanguage.text(en: "Connect with AniList", hu: "Összekötés AniListtal"))
                            .font(.subheadline.bold())
                    }
                    .frame(maxWidth: .infinity, minHeight: 40)
                }
                .disabled(model.linking)
            }
        }
    }

    @ViewBuilder private var syncSection: some View {
        Section(AppLanguage.text(en: "Sync", hu: "Szinkron")) {
            Toggle(AppLanguage.text(en: "Auto-send watched episodes", hu: "Megnézett részek automatikus küldése"),
                   isOn: Binding(get: { model.autosync && model.hasToken },
                                 set: { on in Task { await model.setAutosync(on) } }))
                .disabled(!model.linked || !model.hasToken || model.busy)
            Button {
                Task { await model.importList() }
            } label: {
                HStack {
                    if model.busy { ProgressView().controlSize(.small) }
                    Text(AppLanguage.text(en: "Import my AniList list", hu: "AniList-listám importálása"))
                }
            }
            .disabled(!model.linked || !model.hasToken || model.busy)
            if let last = model.lastSync {
                Text(AppLanguage.text(en: "Last list import: \(last.formatted(date: .abbreviated, time: .shortened))",
                                      hu: "Listaimportálás ideje: \(last.formatted(date: .abbreviated, time: .shortened))"))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Button(AppLanguage.text(en: "Disconnect AniList", hu: "AniList szétkapcsolása"), role: .destructive) {
                Task { await model.unlink() }
            }
            .disabled(!model.linked || model.busy)
        }
    }
}
