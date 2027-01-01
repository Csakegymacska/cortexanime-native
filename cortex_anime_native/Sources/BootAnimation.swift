import SwiftUI

/// Decides whether the boot animation may run. QA/fixture/test launches skip it so
/// screenshots and UI tests never wait behind the intro. (Nonisolated on purpose:
/// CatalogModel.fixture is MainActor-bound; all fixture/QA paths pass `--` arguments.)
enum CortexBootGate {
    static let shouldPlay: Bool = {
        let args = ProcessInfo.processInfo.arguments
        return ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
            && !args.contains { $0.hasPrefix("--") }
    }()
}

/// Short brand boot animation (~1.2s): logo spring-in, wordmark tracking-in, gradient
/// sweep. Tap to skip. Respect Reduce Motion (instant frame + quick fade). Decorative
/// only — content loads behind it and never waits on it.
struct CortexBootAnimation: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    var onDone: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var phase = 0.0
    @State private var finished = false
    @State private var spin10 = 0.0
    var body: some View {
        ZStack {
            Color.cortexBlack.ignoresSafeArea()
            RadialGradient(colors:[Color.cortexPurple.opacity(0.24),Color.cyan.opacity(0.06),.clear],center:.center,startRadius:0,endRadius:430)
                .ignoresSafeArea()
            VStack(spacing:22) {
                ZStack {
                    Circle()
                        .stroke(LinearGradient(colors:[Color.cortexPurple.opacity(0.85),Color.cyan.opacity(0.45)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:2)
                        .frame(width:128,height:128)
                        .scaleEffect(0.92+phase*0.08)
                        .opacity(phase)
                    // 10.0.0: forgodo szaggatott gyuru + sparkle-palya a logo korul
                    Circle()
                        .stroke(Color.cyan.opacity(0.55), style: StrokeStyle(lineWidth:1.5, dash:[6,10]))
                        .frame(width:152,height:152)
                        .rotationEffect(.degrees(spin10))
                        .opacity(phase*0.85)
                    ForEach(0..<6, id:\.self) { i in
                        Image(systemName: i % 2 == 0 ? "sparkle" : "star.fill")
                            .font(.system(size: i % 2 == 0 ? 11 : 8, weight:.bold))
                            .foregroundStyle(i % 2 == 0 ? Color.cyan : Color.yellow)
                            .offset(x: CGFloat(cos(Double(i)/6*2*Double.pi + spin10*0.0174533)*82), y: CGFloat(sin(Double(i)/6*2*Double.pi + spin10*0.0174533)*82))
                            .opacity(phase*(0.35+0.65*abs(sin(spin10*0.06+Double(i)))))
                    }
                    Image("CortexLogo").resizable().scaledToFit()
                        .frame(width:96,height:96)
                        .clipShape(RoundedRectangle(cornerRadius:22,style:.continuous))
                        .scaleEffect(0.82+phase*0.18)
                        .opacity(phase)
                        .shadow(color:Color.cortexPurple.opacity(0.5*phase),radius:24,y:6)
                }
                HStack(spacing:2) {
                    Text("CORTEX").font(.system(size:24,weight:.black)).foregroundStyle(Color.cortexText)
                    Text(" ANIME").font(.system(size:24,weight:.black)).foregroundStyle(Color.cortexPurple)
                }
                .tracking(2+3*(1-phase))
                .opacity(max(0,min(1,(phase-0.12)/0.88)))
                Capsule()
                    .fill(LinearGradient(colors:[.clear,Color.cortexPurple,Color.cyan,.clear],startPoint:.leading,endPoint:.trailing))
                    .frame(width:max(1,190*phase),height:2.5)
                    .opacity(phase > 0.35 ? 1 : 0)
                Text("v\(WhatsNew.version)")
                    .font(.system(size:11,weight:.bold,design:.monospaced))
                    .foregroundStyle(Color.cortexText.opacity(0.5))
                    .opacity(phase > 0.5 ? phase : 0)
            }
            .padding(.bottom,26)
        }
        .contentShape(Rectangle())
        .onTapGesture { finish() }
        .accessibilityHidden(true)
        .task {
            guard !finished else { return }
            if reduceMotion {
                phase = 1
                try? await Task.sleep(for:.milliseconds(120))
                finish(); return
            }
            withAnimation(.spring(response:0.55,dampingFraction:0.78)) { phase = 1 }
            withAnimation(.linear(duration:2.4)) { spin10 = 360 }
            try? await Task.sleep(for:.milliseconds(1150))
            finish()
        }
    }
    private func finish() {
        guard !finished else { return }
        finished = true
        onDone()
    }
}
