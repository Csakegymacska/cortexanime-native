import Foundation

/// 7.4 — a global build; 2.2.5 — in-app language switch.
///
/// The app is English-first: every screen, the player, the studio, chat and the widgets are
/// written in English. This helper decides the handful of sentences (and from 2.2.5 the most
/// visible chrome: tabs, Profile menu, Settings, What's new, search, filters and the local
/// notifications) that have a Hungarian twin.
///
/// 2.2.5: the language is no longer only the device's — the user can pin English or Magyar
/// in Settings ("Language"), stored in `app.language.v1`. "System" keeps the old behaviour.
enum AppLanguage {
    /// "system" follows the phone, the other two pin the language.
    enum Choice: String, CaseIterable {
        case system, english, hungarian
    }

    static let key = "app.language.v1"

    static var choice: Choice {
        get { Choice(rawValue: UserDefaults.standard.string(forKey: Self.key) ?? "") ?? .system }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: Self.key) }
    }

    /// True when the visible language is Hungarian.
    static var isHungarian: Bool {
        switch choice {
        case .hungarian: return true
        case .english: return false
        case .system:
            let code = Locale.preferredLanguages.first?.lowercased() ?? "en"
            return code.hasPrefix("hu")
        }
    }

    /// Two-way text. Keep the English variant first so a missing translation can never leak.
    static func text(en: String, hu: String) -> String {
        isHungarian ? hu : en
    }

    /// A short label for the current language, used by Settings → About.
    static var displayName: String { isHungarian ? "Magyar" : "English" }

    /// The most visible chrome: tabs, Profile menu, Settings, What's new, search, filters.
    /// Keys are the English source strings — a missing entry falls back to English.
    static func tr(_ en: String) -> String {
        isHungarian ? (hungarian[en] ?? en) : en
    }

    static let hungarian: [String: String] = [
        // Tab bar / sections
        "Home": "Főoldal",
        "For You": "Neked",
        "Search": "Keresés",
        "HU Subs": "HU Felirat",
        "Seasonal": "Szezon",
        "Subtitles": "Feliratok",
        "Alerts": "Értesítések",
        "Downloads": "Letöltések",
        "Profile": "Profil",
        "TV": "TV",
        // Profile menu
        "Cortex Lab": "Cortex Lab",
        "Settings": "Beállítások",
        "New in Hungarian": "Új magyar feliratok",
        "Home Screen widget": "Kezdőképernyő widget",
        "FAQ": "GYIK",
        "Privacy Policy": "Adatvédelem",
        "DMCA": "DMCA",
        "Contact": "Kapcsolat",
        "Sign out": "Kijelentkezés",
        // Settings
        "Browse": "Tallózás",
        "Your library": "Könyvtárad",
        "Language": "Nyelv",
        "App language": "App nyelve",
        "System — follows the phone": "Eszköz — a telefon nyelve",
        "Include adult content": "Felnőtt tartalom megjelenítése",
        "Show intro skip": "Intro átugrás megjelenítése",
        "Show outro skip": "Outro átugrás megjelenítése",
        "Automatically play next episode": "Következő epizód automatikus lejátszása",
        "Catalog": "Katalógus",
        "Local history": "Helyi előzmények",
        "Clear watch history": "Előzmények törlése",
        "Build": "Verzió",
        // What's new
        "What's new": "Újdonságok",
        "Continue": "Folytatás",
        "Version": "Verzió",
        // Search / browse
        "Title or original name": "Cím vagy eredeti név",
        "Genre": "Műfaj",
        "Sort": "Rendezés",
        "All genres": "Összes műfaj",
        "Trending": "Felkapott",
        "Score": "Pontszám",
        "Popularity": "Népszerűség",
        "Updated": "Frissített",
        "Load more": "Továbbiak",
        "No titles found": "Nincs találat",
        "Format": "Formátum",
        "All formats": "Összes formátum",
        // Notifications
        "Play episode": "Lejátszás",
        "Remind me in 1 hour": "Emlékeztess 1 óra múlva",
        "Mute this series": "Sorozat némítása"
    ]
}
