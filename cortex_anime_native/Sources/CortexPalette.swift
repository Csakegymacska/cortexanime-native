import SwiftUI
import UIKit
import Combine

struct CortexPalette {
    var accent: Color
    var background: Color
    var panel: Color
    var text: Color
    var secondary: Color
}

/// One saved palette for the whole app, including legacy screens.
/// Changes invalidate views without replacing the root or resetting playback/navigation.
final class CortexPaletteStore: ObservableObject {
    static let shared = CortexPaletteStore()
    let objectWillChange = ObservableObjectPublisher()
    private var token: AnyCancellable?
    private var fingerprint = ""
    private let keys = ["appearance.theme", "appearance.mode", "appearance.custom.enabled",
                        "appearance.custom.accent", "appearance.custom.background", "appearance.custom.panel",
                        "appearance.custom.text", "appearance.custom.secondary"]
    private init() {
        fingerprint = snapshot()
        token = NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification)
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                let next = self.snapshot()
                guard next != self.fingerprint else { return }
                self.fingerprint = next
                self.objectWillChange.send()
            }
    }
    private func snapshot() -> String {
        keys.map { String(describing: UserDefaults.standard.object(forKey: $0)) }.joined(separator: "|")
    }
    var customEnabled: Bool { UserDefaults.standard.bool(forKey: "appearance.custom.enabled") }
    var current: CortexPalette {
        let defaults = UserDefaults.standard
        if customEnabled {
            func color(_ role: String, _ fallback: String) -> Color {
                Color(cortexHex: defaults.string(forKey: "appearance.custom." + role) ?? fallback)
            }
            return CortexPalette(accent: color("accent", "FF3344"), background: color("background", "000000"),
                                 panel: color("panel", "121215"), text: color("text", "F5F5F7"), secondary: color("secondary", "FF7788"))
        }
        let theme = CortexTheme(rawValue: defaults.string(forKey: "appearance.theme") ?? "blackRed") ?? .blackRed
        let mode = defaults.string(forKey: "appearance.mode") ?? "theme"
        let light = mode == "light" || (mode == "system" && UITraitCollection.current.userInterfaceStyle == .light) || (mode == "theme" && theme.light)
        return CortexPalette(accent: theme.accent, background: light ? Color(white: 0.98) : theme.background,
                             panel: light ? Color(white: 0.93) : theme == .oledBlack ? Color(white: 0.045) : Color(white: 0.065),
                             text: light ? Color(white: 0.07) : Color(white: 0.96), secondary: theme.secondary)
    }
}

extension Color {
    init(cortexHex value: String) {
        let clean = value.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "#", with: "")
        let code = clean.count == 6 ? UInt32(clean, radix: 16) ?? 0 : 0
        self.init(.sRGB, red: Double((code >> 16) & 255) / 255, green: Double((code >> 8) & 255) / 255, blue: Double(code & 255) / 255, opacity: 1)
    }
    var cortexHex: String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard UIColor(self).getRed(&r, green: &g, blue: &b, alpha: &a) else { return "000000" }
        return String(format: "%02X%02X%02X", Int((min(1, max(0, r)) * 255).rounded()), Int((min(1, max(0, g)) * 255).rounded()), Int((min(1, max(0, b)) * 255).rounded()))
    }
}

enum CortexPaletteContrast {
    static func luminance(_ hex: String) -> Double {
        let value = UInt32(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0
        func channel(_ shift: UInt32) -> Double {
            let x = Double((value >> shift) & 255) / 255
            return x <= 0.04045 ? x / 12.92 : pow((x + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channel(16) + 0.7152 * channel(8) + 0.0722 * channel(0)
    }
    static func ratio(_ a: String, _ b: String) -> Double {
        let x = luminance(a), y = luminance(b)
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}

struct CustomPaletteSection: View {
    @ObservedObject private var paletteRevision = CortexPaletteStore.shared
    @AppStorage("appearance.custom.enabled") private var enabled = false
    @AppStorage("appearance.custom.accent") private var accent = "FF3344"
    @AppStorage("appearance.custom.background") private var background = "000000"
    @AppStorage("appearance.custom.panel") private var panel = "121215"
    @AppStorage("appearance.custom.text") private var text = "F5F5F7"
    @AppStorage("appearance.custom.secondary") private var secondary = "FF7788"
    @State private var confirmReset = false

    private func binding(_ storage: Binding<String>) -> Binding<Color> {
        Binding(get: { Color(cortexHex: storage.wrappedValue) }, set: { storage.wrappedValue = $0.cortexHex })
    }
    private var contrast: Double { min(CortexPaletteContrast.ratio(text, background), CortexPaletteContrast.ratio(text, panel)) }
    var body: some View {
        Section("Custom palette") {
            Toggle("Use my own colors", isOn: $enabled).accessibilityIdentifier("appearance.custom.enabled")
            Text("Saved on this device. Presets stay available; turning this off restores your selected preset.")
                .font(.caption).foregroundStyle(.secondary)
            Group {
                ColorPicker("Accent", selection: binding($accent), supportsOpacity: false).accessibilityIdentifier("appearance.custom.accent")
                ColorPicker("Background", selection: binding($background), supportsOpacity: false).accessibilityIdentifier("appearance.custom.background")
                ColorPicker("Cards and panels", selection: binding($panel), supportsOpacity: false).accessibilityIdentifier("appearance.custom.panel")
                ColorPicker("Text", selection: binding($text), supportsOpacity: false).accessibilityIdentifier("appearance.custom.text")
                ColorPicker("Secondary accent", selection: binding($secondary), supportsOpacity: false).accessibilityIdentifier("appearance.custom.secondary")
            }
            .disabled(!enabled)
            VStack(alignment: .leading, spacing: 10) {
                Text("CortexAnime").font(.headline).foregroundStyle(Color(cortexHex: text))
                Text("Your palette, your player.").foregroundStyle(Color(cortexHex: text).opacity(0.8))
                Label("Preview", systemImage: "play.fill").foregroundStyle(Color(cortexHex: accent))
                    .padding(12).background(Color(cortexHex: panel), in: RoundedRectangle(cornerRadius: 12))
            }
            .frame(maxWidth: .infinity, alignment: .leading).padding().background(Color(cortexHex: background), in: RoundedRectangle(cornerRadius: 18))
            if enabled && contrast < 4.5 {
                Label("Low text contrast. Choose lighter text or a darker background/panel for readability.", systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(.orange).accessibilityIdentifier("appearance.custom.contrastWarning")
            }
            Button("Reset custom colors", role: .destructive) { confirmReset = true }
                .confirmationDialog("Reset your five custom colors?", isPresented: $confirmReset, titleVisibility: .visible) {
                    Button("Reset colors", role: .destructive) {
                        accent = "FF3344"; background = "000000"; panel = "121215"; text = "F5F5F7"; secondary = "FF7788"
                    }
                }
        }
    }
}
