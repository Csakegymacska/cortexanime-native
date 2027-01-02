import SwiftUI
import UIKit

// MARK: - 5.0.2 Ünnepi rendszer (PRÉMIUM MOTOR — minden szezonra)
//
// Automatikus, dátum-alapú szezonválasztás (a telefon LOCAL ideje szerint):
//   · tél/karácsony:  dec 10 – jan 6  → hatágú hópehely-esés (3 mélységi réteg)
//   · szilveszter:    dec 31 – jan 2  → tűzijáték-csóvák + forgó konfetti
//   · valentin-nap:   feb 7 – 14      → lebegő, lüktető szív-formák
//   · halloween:      okt 24 – 31     → szárnycsapó denevérek
//   · ősz:            okt 1 – 23      → erezett levelek pörgő hullása
//   · tavasz:         márc 20 – ápr 6 → forgó szirmok
//   · nyár:           jún 21 – júl 31 → pulzáló négyágú csillanások
//
// Mindegyik: 3 mélységi réteg (távol → közel), derengés (shadow-filter), pörgés + dőlés,
// nagy széllökés, koppintásra szezon-illő mini-effekt. A réteg a tartalom FELETT rajzol
// (allowsHitTesting = false), a Motion-kapcsoló és a Reduce Motion kikapcsolja a mozgást.

enum HolidaySeason: String, CaseIterable {
    case newYear, winter, valentine, halloween, autumn, spring, summer, none

    static func current(_ date: Date = Date()) -> HolidaySeason {
        let c = Calendar.current
        let m = c.component(.month, from: date)
        let d = c.component(.day, from: date)
        func inRange(_ mo1: Int, _ da1: Int, _ mo2: Int, _ da2: Int) -> Bool {
            if mo1 == mo2 { return m == mo1 && d >= da1 && d <= da2 }
            return m == mo1 && d >= da1 || m == mo2 && d <= da2
        }
        if (m == 12 && d == 31) || (m == 1 && d <= 2) { return .newYear }
        if inRange(12, 10, 1, 6) { return .winter }
        if inRange(2, 7, 2, 14) { return .valentine }
        if inRange(10, 24, 10, 31) { return .halloween }
        if inRange(10, 1, 10, 23) { return .autumn }
        if inRange(3, 20, 4, 6) { return .spring }
        if inRange(6, 21, 7, 31) { return .summer }
        return .none
    }

    var tint: Color {
        switch self {
        case .newYear: return .yellow
        case .winter: return .cyan
        case .valentine: return .pink
        case .halloween: return Color(red: 0.69, green: 0.48, blue: 1)
        case .autumn: return .orange
        case .spring: return .pink
        case .summer: return .yellow
        case .none: return Color.cortexPurple
        }
    }

    var ambientOpacity: Double {
        // 9.0.0: haloványabb réteg — az ünnepi effekt díszítsen, ne takarjon.
        switch self {
        case .newYear: return 0.45
        case .winter: return 0.38
        case .valentine: return 0.38
        case .halloween: return 0.35
        case .autumn: return 0.38
        case .spring: return 0.38
        case .summer: return 0.35
        case .none: return 0
        }
    }

    /// Réteg-paraméterek: arány, méret, sebesség, alfa, sodrás, pörgés — távoltól közelig.
    struct PLayer {
        let portion: Double, minS: Double, maxS: Double
        let minV: Double, maxV: Double
        let minA: Double, maxA: Double
        let minD: Double, maxD: Double
        let twirl: Double
    }

    func layers() -> [PLayer] {
        switch self {
        case .winter:
            return [PLayer(portion: 0.55, minS: 3, maxS: 4.8, minV: 14, maxV: 28, minA: 0.4, maxA: 0.68, minD: 5, maxD: 11, twirl: 0.45),
                    PLayer(portion: 0.3, minS: 5.5, maxS: 8.5, minV: 30, maxV: 50, minA: 0.6, maxA: 0.85, minD: 9, maxD: 19, twirl: 0.75),
                    PLayer(portion: 0.15, minS: 9, maxS: 15, minV: 55, maxV: 90, minA: 0.8, maxA: 1, minD: 14, maxD: 28, twirl: 1)]
        case .valentine:
            return [PLayer(portion: 0.55, minS: 8, maxS: 11, minV: 10, maxV: 18, minA: 0.3, maxA: 0.55, minD: 6, maxD: 12, twirl: 0.25),
                    PLayer(portion: 0.3, minS: 11, maxS: 16, minV: 18, maxV: 30, minA: 0.45, maxA: 0.7, minD: 10, maxD: 20, twirl: 0.3),
                    PLayer(portion: 0.15, minS: 16, maxS: 24, minV: 30, maxV: 48, minA: 0.6, maxA: 0.9, minD: 16, maxD: 30, twirl: 0.4)]
        case .halloween:
            return [PLayer(portion: 0.5, minS: 10, maxS: 14, minV: 8, maxV: 14, minA: 0.3, maxA: 0.5, minD: 20, maxD: 40, twirl: 0.15),
                    PLayer(portion: 0.3, minS: 14, maxS: 19, minV: 12, maxV: 20, minA: 0.45, maxA: 0.65, minD: 26, maxD: 46, twirl: 0.2),
                    PLayer(portion: 0.2, minS: 19, maxS: 26, minV: 16, maxV: 26, minA: 0.6, maxA: 0.85, minD: 34, maxD: 56, twirl: 0.3)]
        case .autumn:
            return [PLayer(portion: 0.55, minS: 7, maxS: 10, minV: 12, maxV: 22, minA: 0.35, maxA: 0.6, minD: 8, maxD: 16, twirl: 0.7),
                    PLayer(portion: 0.3, minS: 10, maxS: 15, minV: 22, maxV: 38, minA: 0.5, maxA: 0.75, minD: 14, maxD: 26, twirl: 0.85),
                    PLayer(portion: 0.15, minS: 15, maxS: 21, minV: 38, maxV: 60, minA: 0.65, maxA: 0.9, minD: 20, maxD: 36, twirl: 1)]
        case .spring:
            return [PLayer(portion: 0.55, minS: 6, maxS: 9, minV: 10, maxV: 18, minA: 0.3, maxA: 0.55, minD: 8, maxD: 16, twirl: 0.6),
                    PLayer(portion: 0.3, minS: 9, maxS: 13, minV: 18, maxV: 30, minA: 0.45, maxA: 0.7, minD: 12, maxD: 24, twirl: 0.75),
                    PLayer(portion: 0.15, minS: 13, maxS: 18, minV: 30, maxV: 46, minA: 0.6, maxA: 0.85, minD: 18, maxD: 32, twirl: 0.9)]
        case .summer:
            return [PLayer(portion: 0.5, minS: 8, maxS: 11, minV: 0, maxV: 0, minA: 0.2, maxA: 0.4, minD: 3, maxD: 8, twirl: 0.2),
                    PLayer(portion: 0.3, minS: 11, maxS: 15, minV: 0, maxV: 0, minA: 0.3, maxA: 0.55, minD: 5, maxD: 10, twirl: 0.25),
                    PLayer(portion: 0.2, minS: 15, maxS: 21, minV: 0, maxV: 0, minA: 0.4, maxA: 0.7, minD: 7, maxD: 14, twirl: 0.3)]
        case .newYear:
            return [PLayer(portion: 0.5, minS: 5, maxS: 7, minV: 20, maxV: 34, minA: 0.4, maxA: 0.6, minD: 8, maxD: 16, twirl: 0.6),
                    PLayer(portion: 0.3, minS: 7, maxS: 10, minV: 34, maxV: 52, minA: 0.5, maxA: 0.75, minD: 12, maxD: 24, twirl: 0.7),
                    PLayer(portion: 0.2, minS: 10, maxS: 14, minV: 52, maxV: 76, minA: 0.65, maxA: 0.9, minD: 18, maxD: 32, twirl: 0.9)]
        case .none:
            return []
        }
    }
}

// MARK: - Koppintás-effektek (ablak-szintű gyűjtő)

final class SeasonFXBursts: ObservableObject {
    static let shared = SeasonFXBursts()
    struct Burst: Identifiable, Equatable {
        let id = UUID()
        let point: CGPoint
        let born: TimeInterval
        let season: HolidaySeason
    }
    @Published private(set) var bursts: [Burst] = []
    private var cleanTimer: Timer?

    func burst(at point: CGPoint) {
        let season = HolidaySeason.current()
        bursts.append(Burst(point: point, born: Date().timeIntervalSinceReferenceDate, season: season))
        bursts = bursts.suffix(6)
        if cleanTimer == nil {
            cleanTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
                guard let self else { return }
                let now = Date().timeIntervalSinceReferenceDate
                self.bursts.removeAll { now - $0.born > 2.0 }
                if self.bursts.isEmpty { self.cleanTimer?.invalidate(); self.cleanTimer = nil }
            }
        }
    }
}

/// Nulla-méretű nézet: a fő ablakhoz ad egy passzív tap-recognizert.
/// Nem nyel el érintést (cancelsTouchesInView = false) — csak elkapja a pontot.
struct WindowTapFX: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        Task { @MainActor in
            for _ in 0..<40 {
                if let window = UIApplication.shared.connectedScenes
                    .compactMap({ $0 as? UIWindowScene })
                    .flatMap({ $0.windows })
                    .first(where: { $0.isKeyWindow }) {
                    if objc_getAssociatedObject(window, &WindowTapFX.attachKey) == nil {
                        let target = WindowTapTarget()
                        let gesture = UITapGestureRecognizer(target: target, action: #selector(WindowTapTarget.tapped(_:)))
                        gesture.cancelsTouchesInView = false
                        window.addGestureRecognizer(gesture)
                        objc_setAssociatedObject(window, &WindowTapFX.attachKey, (target, gesture), .OBJC_ASSOCIATION_RETAIN)
                    }
                    break
                }
                try? await Task.sleep(nanoseconds: 250_000_000)
            }
        }
        return view
    }

    func updateUIView(_ uiView: UIView, context: Context) {}

    private static var attachKey: UInt8 = 0
}

private final class WindowTapTarget: NSObject {
    @objc func tapped(_ gesture: UITapGestureRecognizer) {
        let point = gesture.location(in: nil)
        SeasonFXBursts.shared.burst(at: CGPoint(x: point.x, y: point.y))
    }
}

// MARK: - A réteg

enum SeasonFX {
    struct Overlay: View {
        @ObservedObject private var bursts = SeasonFXBursts.shared

        var body: some View {
            // 12.0.0 PERF: 20fps elég a hulló részecskékhez (korábban 60fps, minden képernyőn újrarajzolt).
            TimelineView(.animation(minimumInterval: 1.0 / 20.0)) { timeline in
                Self.canvas(date: timeline.date, bursts: bursts.bursts)
            }
            .allowsHitTesting(false)
            .background(WindowTapFX().frame(width: 0, height: 0))
        }

        private static func canvas(date: Date, bursts: [SeasonFXBursts.Burst]) -> some View {
            Canvas { context, size in
                render(date: date, bursts: bursts, in: &context, size: size)
            }
        }

        private static func render(date: Date, bursts: [SeasonFXBursts.Burst], in context: inout GraphicsContext, size: CGSize) {
            let t = date.timeIntervalSinceReferenceDate
            let season = HolidaySeason.current()
            let motionOn = UserDefaults.standard.object(forKey: MotionSettings.key) as? Bool ?? true
            let animated = motionOn && !UIAccessibility.isReduceMotionEnabled
            let tt = animated ? t : floor(t / 3600) * 3600
            if season.ambientOpacity > 0 {
                context.opacity = season.ambientOpacity
                drawSeason(season, in: &context, size: size, t: tt)
            }
            context.opacity = 1
            for burst in bursts {
                drawBurst(season: burst.season, at: burst.point, age: tt - burst.born, in: &context)
            }
        }

        // MARK: formák (egység-koordinátában, skálázva rajzoljuk)

        private static let flakeGeometry: Path = {
            var p = Path()
            for k in 0..<6 {
                let a = Double(k) * .pi / 3
                let ca = cos(a), sa = sin(a)
                p.move(to: CGPoint(x: 0, y: 0))
                p.addLine(to: CGPoint(x: ca, y: sa))
                for (sp, len) in [(0.45, 0.34), (0.72, 0.24)] {
                    let bx = ca * sp, by = sa * sp
                    for side in [-1.0, 1.0] {
                        let ba = a + side * (.pi / 3) * 0.55
                        p.move(to: CGPoint(x: bx, y: by))
                        p.addLine(to: CGPoint(x: bx + cos(ba) * len, y: by + sin(ba) * len))
                    }
                }
            }
            return p
        }()

        private static let heartGeometry: Path = {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: 0.55))
            p.addCurve(to: CGPoint(x: 1, y: -0.15), control1: CGPoint(x: 0.5, y: 0.9), control2: CGPoint(x: 1.05, y: 0.3))
            p.addCurve(to: CGPoint(x: 0, y: -0.65), control1: CGPoint(x: 0.95, y: -0.55), control2: CGPoint(x: 0.45, y: -0.95))
            p.addCurve(to: CGPoint(x: -1, y: -0.15), control1: CGPoint(x: -0.45, y: -0.95), control2: CGPoint(x: -0.95, y: -0.55))
            p.addCurve(to: CGPoint(x: 0, y: 0.55), control1: CGPoint(x: -1.05, y: 0.3), control2: CGPoint(x: -0.5, y: 0.9))
            return p
        }()

        private static let batGeometry: Path = {
            var p = Path()
            p.addEllipse(in: CGRect(x: -0.12, y: -0.3, width: 0.24, height: 0.62))
            p.move(to: CGPoint(x: -0.08, y: -0.26))
            p.addLine(to: CGPoint(x: -0.15, y: -0.52))
            p.addLine(to: CGPoint(x: -0.01, y: -0.3))
            p.closeSubpath()
            p.move(to: CGPoint(x: 0.08, y: -0.26))
            p.addLine(to: CGPoint(x: 0.15, y: -0.52))
            p.addLine(to: CGPoint(x: 0.01, y: -0.3))
            p.closeSubpath()
            for s in [-1.0, 1.0] {
                p.move(to: CGPoint(x: s * 0.1, y: -0.12))
                p.addCurve(to: CGPoint(x: s * 1.0, y: -0.34), control1: CGPoint(x: s * 0.4, y: -0.52), control2: CGPoint(x: s * 0.72, y: -0.5))
                p.addLine(to: CGPoint(x: s * 0.94, y: -0.1))
                p.addLine(to: CGPoint(x: s * 0.68, y: -0.18))
                p.addLine(to: CGPoint(x: s * 0.52, y: 0.02))
                p.addLine(to: CGPoint(x: s * 0.32, y: -0.1))
                p.addLine(to: CGPoint(x: s * 0.1, y: 0.14))
                p.closeSubpath()
            }
            return p
        }()

        private static let leafGeometry: Path = {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: 0.6))
            p.addQuadCurve(to: CGPoint(x: 0.55, y: -0.1), control: CGPoint(x: 0.5, y: 0.45))
            p.addQuadCurve(to: CGPoint(x: 0, y: -0.6), control: CGPoint(x: 0.35, y: -0.45))
            p.addQuadCurve(to: CGPoint(x: -0.55, y: -0.1), control: CGPoint(x: -0.35, y: -0.45))
            p.addQuadCurve(to: CGPoint(x: 0, y: 0.6), control: CGPoint(x: -0.5, y: 0.45))
            return p
        }()

        private static let leafVein: Path = {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: 0.55))
            p.addLine(to: CGPoint(x: 0, y: -0.5))
            return p
        }()

        private static let petalGeometry: Path = {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: -0.6))
            p.addCurve(to: CGPoint(x: 0.42, y: 0.1), control1: CGPoint(x: 0.3, y: -0.5), control2: CGPoint(x: 0.42, y: -0.2))
            p.addCurve(to: CGPoint(x: 0, y: 0.6), control1: CGPoint(x: 0.3, y: 0.35), control2: CGPoint(x: 0.12, y: 0.5))
            p.addCurve(to: CGPoint(x: -0.42, y: 0.1), control1: CGPoint(x: -0.12, y: 0.5), control2: CGPoint(x: -0.3, y: 0.35))
            p.addCurve(to: CGPoint(x: 0, y: -0.6), control1: CGPoint(x: -0.42, y: -0.2), control2: CGPoint(x: -0.3, y: -0.5))
            return p
        }()

        private static let starGeometry: Path = {
            var p = Path()
            let R = 1.0, r0 = 0.16
            p.move(to: CGPoint(x: 0, y: -R))
            p.addLine(to: CGPoint(x: r0, y: -r0))
            p.addLine(to: CGPoint(x: R, y: 0))
            p.addLine(to: CGPoint(x: r0, y: r0))
            p.addLine(to: CGPoint(x: 0, y: R))
            p.addLine(to: CGPoint(x: -r0, y: r0))
            p.addLine(to: CGPoint(x: -R, y: 0))
            p.addLine(to: CGPoint(x: -r0, y: -r0))
            p.closeSubpath()
            return p
        }()

        private static func seeded(_ i: Int, _ k: Int) -> Double {
            let x = sin(Double(i * 977 + k * 131) * 12.9898) * 43758.5453
            return x - Double(Int(x))
        }

        /// Skálázott forma-rajzolás a jelenlegi transzformon belül.
        private static func drawShape(_ path: Path, scale: Double, fill: Color, in context: inout GraphicsContext) {
            context.scaleBy(x: scale, y: scale)
            context.fill(path, with: .color(fill))
            context.scaleBy(x: 1 / scale, y: 1 / scale)
        }

        // MARK: szezonok

        private static func drawSeason(_ season: HolidaySeason, in context: inout GraphicsContext, size: CGSize, t: TimeInterval) {
            let gustX = sin(t * 0.1) * 90
            switch season {
            case .winter:
                let layers = season.layers()
                let count = min(60, max(24, size.width * size.height / 14000))
                for li in 0..<layers.count {
                    let L = layers[li]
                    let n = max(1, Int((count * L.portion).rounded()))
                    let depth = 0.6 + 0.35 * Double(li)
                    context.addFilter(.shadow(color: Color(red: 0.667, green: 0.843, blue: 1).opacity(0.35 + 0.3 * Double(li) / 2), radius: 3 + 6 * Double(li), x: 0, y: 0))
                    for i in 0..<n {
                        let seed = i * 977 + li * 131 + 17
                        let s1 = seeded(seed, 1), s2 = seeded(seed, 2), s3 = seeded(seed, 3), s4 = seeded(seed, 4), s5 = seeded(seed, 5), s6 = seeded(seed, 6)
                        let r = L.minS + s1 * (L.maxS - L.minS)
                        let speed = L.minV + s2 * (L.maxV - L.minV)
                        let alpha = L.minA + s3 * (L.maxA - L.minA)
                        let sway = L.minD + s4 * (L.maxD - L.minD)
                        let freq = 0.3 + s5 * 0.55
                        let phase = s6 * 2 * .pi
                        let spin = 0.55 * (s1 * 2 - 1) * L.twirl
                        var y = (s3 * (size.height + 80) + t * speed).truncatingRemainder(dividingBy: size.height + 80) - 40
                        if y < -40 { y += size.height + 80 }
                        var x = (s4 * size.width + gustX * depth + sin(t * freq + phase) * sway * freq).truncatingRemainder(dividingBy: size.width + 60)
                        if x < 0 { x += size.width + 60 }
                        x -= 30
                        let angle = Angle.radians(phase + t * spin)
                        let flip = 0.45 + 0.55 * abs(cos(t * (0.5 + s2 * 0.7) + phase))
                        context.translateBy(x: x, y: y)
                        context.rotate(by: angle)
                        context.scaleBy(x: r * flip, y: r)
                        context.stroke(flakeGeometry, with: .color(.white.opacity(alpha)), lineWidth: 0.12)
                        context.fill(Path(ellipseIn: CGRect(x: -0.2, y: -0.2, width: 0.4, height: 0.4)), with: .color(.white.opacity(min(1, alpha + 0.15))))
                        context.scaleBy(x: 1 / max(0.001, r * flip), y: 1 / max(0.001, r))
                        context.rotate(by: -angle)
                        context.translateBy(x: -x, y: -y)
                    }
                    context.addFilter(.shadow(color: .clear, radius: 0, x: 0, y: 0))
                }

            case .newYear:
                // Tűzijáték csóvákkal (radiális vonalak, gravitációs hullás) + forgó konfetti.
                let period = 2.4
                for k in 0..<2 {
                    let slot = t / period - Double(k) * 0.5
                    if slot > 0 {
                        let age = slot - floor(slot)
                        let seed = Int(floor(slot))
                        let cx = size.width * (0.15 + seeded(seed, 7) * 0.7)
                        let cy = size.height * (0.12 + seeded(seed, 8) * 0.3)
                        let colors: [Color] = [.yellow, .pink, .cyan, .orange]
                        let color = colors[seed % colors.count]
                        let progress = min(age / 1.5, 1)
                        let radius = progress * (46 + seeded(seed, 9) * 44)
                        let alpha = (1 - progress) * 0.9
                        let drop = progress * progress * 18
                        context.addFilter(.shadow(color: color.opacity(0.5), radius: 4, x: 0, y: 0))
                        for j in 0..<16 {
                            let ang = Double(j) / 16 * 2 * .pi + Double(seed)
                            var line = Path()
                            line.move(to: CGPoint(x: cx + cos(ang) * radius * 0.8, y: cy + sin(ang) * radius * 0.8 + drop))
                            line.addLine(to: CGPoint(x: cx + cos(ang) * radius, y: cy + sin(ang) * radius + drop))
                            context.stroke(line, with: .color(color.opacity(alpha)), lineWidth: 2.2)
                        }
                        context.addFilter(.shadow(color: .clear, radius: 0, x: 0, y: 0))
                    }
                }
                let layers = season.layers()
                let count = min(32, max(14, size.width * size.height / 20000))
                let confettiColors: [Color] = [.yellow, .white, .pink, .cyan]
                for li in 0..<layers.count {
                    let L = layers[li]
                    let n = max(1, Int((count * L.portion).rounded()))
                    for i in 0..<n {
                        let seed = i * 613 + li * 89 + 23
                        let s1 = seeded(seed, 1), s2 = seeded(seed, 2), s3 = seeded(seed, 3), s4 = seeded(seed, 4)
                        let w = 4 + s1 * 3, h = 7 + s2 * 5
                        let speed = L.minV + s3 * (L.maxV - L.minV)
                        let alpha = L.minA + s4 * (L.maxA - L.minA)
                        var x = (s2 * size.width + sin(t * 0.8 + Double(i) * 1.7) * 22).truncatingRemainder(dividingBy: max(1, size.width))
                        if x < 0 { x += size.width }
                        var y = (s3 * (size.height + 80) + t * speed).truncatingRemainder(dividingBy: size.height + 80) - 40
                        let angle = Angle.radians(t * (1.2 + s1) + Double(i))
                        context.translateBy(x: x, y: y)
                        context.rotate(by: angle)
                        context.fill(Path(roundedRect: CGRect(x: -w / 2, y: -h / 2, width: w, height: h), cornerRadius: 1.6), with: .color(confettiColors[i % 4].opacity(alpha)))
                        context.rotate(by: -angle)
                        context.translateBy(x: -x, y: -y)
                    }
                }

            case .valentine:
                // Lebegő, lüktető szív-formák felfelé (3 réteg, rózsa-árnyalatok).
                let layers = season.layers()
                let count = min(26, max(12, size.width * size.height / 24000))
                for li in 0..<layers.count {
                    let L = layers[li]
                    let n = max(1, Int((count * L.portion).rounded()))
                    context.addFilter(.shadow(color: Color.pink.opacity(0.4 + 0.3 * Double(li) / 2), radius: 3 + 5 * Double(li), x: 0, y: 0))
                    for i in 0..<n {
                        let seed = i * 613 + li * 131 + 31
                        let s1 = seeded(seed, 1), s2 = seeded(seed, 2), s3 = seeded(seed, 3), s4 = seeded(seed, 4)
                        let r = L.minS + s1 * (L.maxS - L.minS)
                        let speed = L.minV + s2 * (L.maxV - L.minV)
                        let alpha = L.minA + s3 * (L.maxA - L.minA)
                        let sway = L.minD + s4 * (L.maxD - L.minD)
                        let freq = 0.4 + s1 * 0.5
                        let phase = s2 * 2 * .pi
                        let pulse = 1 + 0.14 * sin(t * 2.2 + phase)
                        let y = size.height + 30 - ((s3 * (size.height + 90) + t * speed).truncatingRemainder(dividingBy: size.height + 90))
                        var x = (s4 * size.width + sin(t * freq + phase) * sway).truncatingRemainder(dividingBy: max(1, size.width))
                        if x < 0 { x += size.width }
                        let tilt = sin(t * freq + phase) * 0.22
                        let pink = s1 > 0.5 ? Color.pink : Color(red: 1, green: 0.42, blue: 0.56)
                        context.translateBy(x: x, y: y)
                        context.rotate(by: Angle.radians(tilt))
                        context.scaleBy(x: r * pulse, y: r * pulse)
                        context.fill(heartGeometry, with: .color(pink.opacity(alpha)))
                        context.scaleBy(x: 1 / (r * pulse), y: 1 / (r * pulse))
                        context.rotate(by: -Angle.radians(tilt))
                        context.translateBy(x: -x, y: -y)
                    }
                    context.addFilter(.shadow(color: .clear, radius: 0, x: 0, y: 0))
                }

            case .halloween:
                // Szárnycsapó denevérek: lebegés + szárny-lapítás (skálázott forma, lila derengés).
                let layers = season.layers()
                let count = min(14, max(6, size.width * size.height / 45000))
                for li in 0..<layers.count {
                    let L = layers[li]
                    let n = max(1, Int((count * L.portion).rounded()))
                    context.addFilter(.shadow(color: Color(red: 0.59, green: 0.35, blue: 1).opacity(0.35 + 0.3 * Double(li) / 2), radius: 3 + 5 * Double(li), x: 0, y: 0))
                    for i in 0..<n {
                        let seed = i * 719 + li * 149 + 37
                        let s1 = seeded(seed, 1), s2 = seeded(seed, 2), s3 = seeded(seed, 3), s4 = seeded(seed, 4)
                        let r = L.minS + s1 * (L.maxS - L.minS)
                        let alpha = L.minA + s2 * (L.maxA - L.minA)
                        let drift = L.minD + s3 * (L.maxD - L.minD)
                        let phase = s4 * 2 * .pi
                        let anchorY = size.height * (0.1 + s2 * 0.5)
                        let flap = 0.62 + 0.38 * abs(sin(t * 6 + phase))
                        let x = (s1 * size.width + sin(t * (0.5 + s3 * 0.4) + phase) * drift).truncatingRemainder(dividingBy: max(1, size.width + 80))
                        let y = anchorY + sin(t * 0.8 + phase) * 20
                        let bodyColor = Color(hue: 0.72, saturation: 0.45, brightness: 0.18 + Double(li) * 0.12)
                        context.translateBy(x: x, y: y)
                        context.rotate(by: Angle.radians(sin(t * 0.9 + phase) * 0.12))
                        context.scaleBy(x: r, y: r * flap)
                        context.fill(batGeometry, with: .color(bodyColor.opacity(alpha + 0.15)))
                        context.scaleBy(x: 1 / r, y: 1 / (r * flap))
                        context.rotate(by: -Angle.radians(sin(t * 0.9 + phase) * 0.12))
                        context.translateBy(x: -x, y: -y)
                    }
                    context.addFilter(.shadow(color: .clear, radius: 0, x: 0, y: 0))
                }

            case .autumn:
                // Erezett levelek pörgő hullása (őszi paletta, meleg derengés).
                let layers = season.layers()
                let count = min(30, max(14, size.width * size.height / 18000))
                let palette: [Color] = [Color(red: 0.91, green: 0.52, blue: 0.17), Color(red: 0.84, green: 0.27, blue: 0.25), Color(red: 0.9, green: 0.63, blue: 0.24), Color(red: 0.71, green: 0.4, blue: 0.11), Color(red: 0.81, green: 0.36, blue: 0.18)]
                for li in 0..<layers.count {
                    let L = layers[li]
                    let n = max(1, Int((count * L.portion).rounded()))
                    context.addFilter(.shadow(color: Color.orange.opacity(0.3 + 0.2 * Double(li) / 2), radius: 3 + 4 * Double(li), x: 0, y: 0))
                    for i in 0..<n {
                        let seed = i * 811 + li * 167 + 41
                        let s1 = seeded(seed, 1), s2 = seeded(seed, 2), s3 = seeded(seed, 3), s4 = seeded(seed, 4), s5 = seeded(seed, 5)
                        let r = L.minS + s1 * (L.maxS - L.minS)
                        let speed = L.minV + s2 * (L.maxV - L.minV)
                        let alpha = L.minA + s3 * (L.maxA - L.minA)
                        let sway = L.minD + s4 * (L.maxD - L.minD)
                        let freq = 0.4 + s5 * 0.5
                        let phase = s1 * 2 * .pi
                        let spin = 0.6 * (s2 * 2 - 1) * L.twirl
                        var y = (s3 * (size.height + 80) + t * speed).truncatingRemainder(dividingBy: size.height + 80) - 40
                        if y < -40 { y += size.height + 80 }
                        var x = (s4 * size.width + gustX * (0.6 + 0.35 * Double(li)) + sin(t * freq + phase) * sway * freq).truncatingRemainder(dividingBy: size.width + 60)
                        if x < 0 { x += size.width + 60 }
                        x -= 30
                        let angle = Angle.radians(phase + t * spin)
                        let flip = 0.4 + 0.6 * abs(cos(t * (0.5 + s2 * 0.7) + phase))
                        let leafColor = palette[(i + li) % palette.count]
                        context.translateBy(x: x, y: y)
                        context.rotate(by: angle)
                        context.scaleBy(x: r * flip, y: r)
                        context.fill(leafGeometry, with: .color(leafColor.opacity(alpha)))
                        context.stroke(leafVein, with: .color(Color(red: 0.47, green: 0.24, blue: 0.04).opacity(alpha * 0.7)), lineWidth: 0.08)
                        context.scaleBy(x: 1 / max(0.001, r * flip), y: 1 / max(0.001, r))
                        context.rotate(by: -angle)
                        context.translateBy(x: -x, y: -y)
                    }
                    context.addFilter(.shadow(color: .clear, radius: 0, x: 0, y: 0))
                }

            case .spring:
                // Forgó szirmok (rózsaszín-fehér paletta, puha derengés).
                let layers = season.layers()
                let count = min(28, max(12, size.width * size.height / 20000))
                for li in 0..<layers.count {
                    let L = layers[li]
                    let n = max(1, Int((count * L.portion).rounded()))
                    context.addFilter(.shadow(color: Color.pink.opacity(0.3 + 0.3 * Double(li) / 2), radius: 3 + 5 * Double(li), x: 0, y: 0))
                    for i in 0..<n {
                        let seed = i * 907 + li * 173 + 43
                        let s1 = seeded(seed, 1), s2 = seeded(seed, 2), s3 = seeded(seed, 3), s4 = seeded(seed, 4), s5 = seeded(seed, 5)
                        let r = L.minS + s1 * (L.maxS - L.minS)
                        let speed = L.minV + s2 * (L.maxV - L.minV)
                        let alpha = L.minA + s3 * (L.maxA - L.minA)
                        let sway = L.minD + s4 * (L.maxD - L.minD)
                        let freq = 0.4 + s5 * 0.5
                        let phase = s1 * 2 * .pi
                        let spin = 0.55 * (s2 * 2 - 1) * L.twirl
                        var y = (s3 * (size.height + 80) + t * speed).truncatingRemainder(dividingBy: size.height + 80) - 40
                        if y < -40 { y += size.height + 80 }
                        var x = (s4 * size.width + gustX * (0.6 + 0.35 * Double(li)) + sin(t * freq + phase) * sway * freq).truncatingRemainder(dividingBy: size.width + 60)
                        if x < 0 { x += size.width + 60 }
                        x -= 30
                        let angle = Angle.radians(phase + t * spin)
                        let flip = 0.45 + 0.55 * abs(cos(t * (0.5 + s2 * 0.7) + phase))
                        let petalColor = i % 4 == 0 ? Color.white : Color.pink
                        context.translateBy(x: x, y: y)
                        context.rotate(by: angle)
                        context.scaleBy(x: r * flip, y: r)
                        context.fill(petalGeometry, with: .color(petalColor.opacity(alpha)))
                        context.scaleBy(x: 1 / max(0.001, r * flip), y: 1 / max(0.001, r))
                        context.rotate(by: -angle)
                        context.translateBy(x: -x, y: -y)
                    }
                    context.addFilter(.shadow(color: .clear, radius: 0, x: 0, y: 0))
                }

            case .summer:
                // Pulzáló négyágú csillanások (arany derengés, lassú lebegés).
                let layers = season.layers()
                let count = min(22, max(10, size.width * size.height / 26000))
                for li in 0..<layers.count {
                    let L = layers[li]
                    let n = max(1, Int((count * L.portion).rounded()))
                    context.addFilter(.shadow(color: Color.yellow.opacity(0.4 + 0.3 * Double(li) / 2), radius: 4 + 5 * Double(li), x: 0, y: 0))
                    for i in 0..<n {
                        let seed = i * 1013 + li * 181 + 47
                        let s1 = seeded(seed, 1), s2 = seeded(seed, 2), s3 = seeded(seed, 3), s4 = seeded(seed, 4)
                        let r = L.minS + s1 * (L.maxS - L.minS)
                        let alpha = L.minA + s2 * (L.maxA - L.minA)
                        let drift = L.minD + s3 * (L.maxD - L.minD)
                        let phase = s4 * 2 * .pi
                        let pulse = max(0, sin(t * (1.5 + s3 * 1.2) + phase))
                        let x = (s1 * size.width + sin(t * 0.3 + phase) * drift).truncatingRemainder(dividingBy: max(1, size.width))
                        let y = s2 * size.height + sin(t * 0.45 + phase) * 10
                        context.translateBy(x: x, y: y)
                        context.rotate(by: Angle.radians(phase + t * 0.15 * L.twirl))
                        context.scaleBy(x: r * (0.75 + 0.45 * pulse), y: r * (0.75 + 0.45 * pulse))
                        context.fill(starGeometry, with: .color(Color(red: 1, green: 0.9, blue: 0.62).opacity(alpha * (0.5 + 0.5 * pulse))))
                        context.scaleBy(x: 1 / max(0.001, r * (0.75 + 0.45 * pulse)), y: 1 / max(0.001, r * (0.75 + 0.45 * pulse)))
                        context.rotate(by: -Angle.radians(phase + t * 0.15 * L.twirl))
                        context.translateBy(x: -x, y: -y)
                    }
                    context.addFilter(.shadow(color: .clear, radius: 0, x: 0, y: 0))
                }

            case .none:
                break
            }
        }

        // MARK: koppintás-burst (szezon-forma mini-részecskék)

        private static func drawBurst(season: HolidaySeason, at point: CGPoint, age: TimeInterval, in context: inout GraphicsContext) {
            guard age >= 0, age < 1.4 else { return }
            let progress = age / 1.4
            let alpha = (1 - progress) * 0.8
            let spread = progress * 60
            let tint = season.tint
            let shape: Path?
            switch season {
            case .winter: shape = flakeGeometry
            case .valentine: shape = heartGeometry
            case .autumn: shape = leafGeometry
            case .spring: shape = petalGeometry
            case .summer: shape = starGeometry
            default: shape = nil
            }
            for j in 0..<9 {
                let ang = Double(j) / 9 * 2 * .pi + 0.3
                let dist = spread * (0.55 + Double(j % 5) * 0.11)
                let px = point.x + cos(ang) * dist
                let py = point.y + sin(ang) * dist + progress * progress * 46
                if let shape, j % 3 != 0 {
                    let size = 5 + Double(j % 3) * 1.5
                    context.translateBy(x: px, y: py)
                    context.rotate(by: Angle.radians(progress * 2 + Double(j)))
                    context.scaleBy(x: size, y: size)
                    context.fill(shape, with: .color(tint.opacity(alpha)))
                    context.scaleBy(x: 1 / size, y: 1 / size)
                    context.rotate(by: -Angle.radians(progress * 2 + Double(j)))
                    context.translateBy(x: -px, y: -py)
                } else {
                    context.fill(Path(ellipseIn: CGRect(x: px - 2.4, y: py - 2.4, width: 4.8, height: 4.8)), with: .color(tint.opacity(alpha)))
                }
            }
        }
    }
}
