import SwiftUI

// MARK: - 10.0.0 · Banner decorations, XP milestones, profile XP bar
//
// A banner dekoraciok kulon katalogus (CortexBannerDecoration), kulon
// raktar (BannerDecorationStore), de a meglevő kreditrendszerbol vasarolhato
// (CreditStore.buy). A profilfejlec bannerere animated overlaykent kerul.
// Minden stilus determinisztikus (sin/cos seed), igy ket keszulek ugyanazt
// rajzolja, es semmi nem toltodik le halozatrol.

enum BannerFxStyle: String, CaseIterable, Identifiable {
    case starfield, sakuraFall, emberRise, nebulaWaves, auroraCurtain, rainLines
    case petalSwirl, galaxySpin, frostEdge, flameEdge, cometField, bubbleRise
    // 11.0.0 PRISM premium styles
    case nebulaClouds, starfallRain, sakuraStorm, phoenixEmbers, crystalRain, moonClouds
    var id: String { rawValue }
    var title: String {
        switch self {
        case .starfield: return "Starfield"
        case .sakuraFall: return "Sakura Rain"
        case .emberRise: return "Ember Rise"
        case .nebulaWaves: return "Nebula Waves"
        case .auroraCurtain: return "Aurora Curtain"
        case .rainLines: return "Rain Lines"
        case .petalSwirl: return "Petal Swirl"
        case .galaxySpin: return "Galaxy Spin"
        case .frostEdge: return "Frost Edge"
        case .flameEdge: return "Flame Edge"
        case .cometField: return "Comets"
        case .bubbleRise: return "Bubbles"
        case .nebulaClouds: return "Nebula Clouds"
        case .starfallRain: return "Starfall Rain"
        case .sakuraStorm: return "Sakura Storm"
        case .phoenixEmbers: return "Phoenix Embers"
        case .crystalRain: return "Crystal Rain"
        case .moonClouds: return "Moon Clouds"
        }
    }
}

struct CortexBannerDecoration: Identifiable, Hashable {
    let id: String
    let name: String
    let style: BannerFxStyle
    let rarity: Int
    let price: Int
    let colors: [Color]
    /// Milestone-kulonlegessegek nem vasarolhatok, csak szint-jutalomkent jarnek.
    var milestoneOnly: Bool = false

    var rarityName: String { ["Common", "Rare", "Epic", "Legendary"][min(rarity, 3)] }
    var rarityColor: Color {
        switch rarity {
        case 1: return .cyan
        case 2: return Color.cortexPurple
        case 3: return .yellow
        default: return Color(white: 0.62)
        }
    }
    var primary: Color { colors.first ?? Color.cortexPurple }
    var secondary: Color { colors.count > 1 ? colors[1] : primary }

    private static func d(_ id: String, _ name: String, _ style: BannerFxStyle, _ rarity: Int, _ price: Int, _ colors: [Color], milestoneOnly: Bool = false) -> CortexBannerDecoration {
        CortexBannerDecoration(id: id, name: name, style: style, rarity: rarity, price: price, colors: colors, milestoneOnly: milestoneOnly)
    }

    static let all: [CortexBannerDecoration] = [
        // ---- 10.0.0: 240 banner dekoracio (20 paletta x 12 stilus) ----
        d("banner9_emberglass_starfield", "Ember Glass Starfield", .starfield, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_sakura", "Ember Glass Sakura Rain", .sakuraFall, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_ember", "Ember Glass Ember Rise", .emberRise, 0, 80, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_nebula", "Ember Glass Nebula Waves", .nebulaWaves, 0, 120, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_aurora", "Ember Glass Aurora Curtain", .auroraCurtain, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_rain", "Ember Glass Rain Lines", .rainLines, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_petal", "Ember Glass Petal Swirl", .petalSwirl, 0, 80, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_galaxy", "Ember Glass Galaxy Spin", .galaxySpin, 0, 120, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_frost", "Ember Glass Frost Edge", .frostEdge, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_flame", "Ember Glass Flame Edge", .flameEdge, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_comet", "Ember Glass Comet Field", .cometField, 0, 80, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_emberglass_bubble", "Ember Glass Bubble Rise", .bubbleRise, 0, 120, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner9_oceanmist_starfield", "Ocean Mist Starfield", .starfield, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_sakura", "Ocean Mist Sakura Rain", .sakuraFall, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_ember", "Ocean Mist Ember Rise", .emberRise, 0, 80, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_nebula", "Ocean Mist Nebula Waves", .nebulaWaves, 0, 120, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_aurora", "Ocean Mist Aurora Curtain", .auroraCurtain, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_rain", "Ocean Mist Rain Lines", .rainLines, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_petal", "Ocean Mist Petal Swirl", .petalSwirl, 0, 80, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_galaxy", "Ocean Mist Galaxy Spin", .galaxySpin, 0, 120, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_frost", "Ocean Mist Frost Edge", .frostEdge, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_flame", "Ocean Mist Flame Edge", .flameEdge, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_comet", "Ocean Mist Comet Field", .cometField, 0, 80, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_oceanmist_bubble", "Ocean Mist Bubble Rise", .bubbleRise, 0, 120, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner9_sakurasilk_starfield", "Sakura Silk Starfield", .starfield, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_sakura", "Sakura Silk Sakura Rain", .sakuraFall, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_ember", "Sakura Silk Ember Rise", .emberRise, 0, 80, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_nebula", "Sakura Silk Nebula Waves", .nebulaWaves, 0, 120, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_aurora", "Sakura Silk Aurora Curtain", .auroraCurtain, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_rain", "Sakura Silk Rain Lines", .rainLines, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_petal", "Sakura Silk Petal Swirl", .petalSwirl, 0, 80, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_galaxy", "Sakura Silk Galaxy Spin", .galaxySpin, 0, 120, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_frost", "Sakura Silk Frost Edge", .frostEdge, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_flame", "Sakura Silk Flame Edge", .flameEdge, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_comet", "Sakura Silk Comet Field", .cometField, 0, 80, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_sakurasilk_bubble", "Sakura Silk Bubble Rise", .bubbleRise, 0, 120, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner9_mintmeadow_starfield", "Mint Meadow Starfield", .starfield, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_sakura", "Mint Meadow Sakura Rain", .sakuraFall, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_ember", "Mint Meadow Ember Rise", .emberRise, 0, 80, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_nebula", "Mint Meadow Nebula Waves", .nebulaWaves, 0, 120, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_aurora", "Mint Meadow Aurora Curtain", .auroraCurtain, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_rain", "Mint Meadow Rain Lines", .rainLines, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_petal", "Mint Meadow Petal Swirl", .petalSwirl, 0, 80, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_galaxy", "Mint Meadow Galaxy Spin", .galaxySpin, 0, 120, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_frost", "Mint Meadow Frost Edge", .frostEdge, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_flame", "Mint Meadow Flame Edge", .flameEdge, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_comet", "Mint Meadow Comet Field", .cometField, 0, 80, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_mintmeadow_bubble", "Mint Meadow Bubble Rise", .bubbleRise, 0, 120, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner9_nebuladrift_starfield", "Nebula Drift Starfield", .starfield, 1, 250, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_sakura", "Nebula Drift Sakura Rain", .sakuraFall, 1, 265, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_ember", "Nebula Drift Ember Rise", .emberRise, 1, 280, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_nebula", "Nebula Drift Nebula Waves", .nebulaWaves, 1, 295, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_aurora", "Nebula Drift Aurora Curtain", .auroraCurtain, 1, 310, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_rain", "Nebula Drift Rain Lines", .rainLines, 1, 325, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_petal", "Nebula Drift Petal Swirl", .petalSwirl, 1, 340, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_galaxy", "Nebula Drift Galaxy Spin", .galaxySpin, 1, 355, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_frost", "Nebula Drift Frost Edge", .frostEdge, 1, 370, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_flame", "Nebula Drift Flame Edge", .flameEdge, 1, 385, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_comet", "Nebula Drift Comet Field", .cometField, 1, 400, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_nebuladrift_bubble", "Nebula Drift Bubble Rise", .bubbleRise, 1, 415, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner9_lagoonpearl_starfield", "Lagoon Pearl Starfield", .starfield, 1, 250, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_sakura", "Lagoon Pearl Sakura Rain", .sakuraFall, 1, 265, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_ember", "Lagoon Pearl Ember Rise", .emberRise, 1, 280, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_nebula", "Lagoon Pearl Nebula Waves", .nebulaWaves, 1, 295, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_aurora", "Lagoon Pearl Aurora Curtain", .auroraCurtain, 1, 310, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_rain", "Lagoon Pearl Rain Lines", .rainLines, 1, 325, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_petal", "Lagoon Pearl Petal Swirl", .petalSwirl, 1, 340, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_galaxy", "Lagoon Pearl Galaxy Spin", .galaxySpin, 1, 355, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_frost", "Lagoon Pearl Frost Edge", .frostEdge, 1, 370, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_flame", "Lagoon Pearl Flame Edge", .flameEdge, 1, 385, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_comet", "Lagoon Pearl Comet Field", .cometField, 1, 400, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_lagoonpearl_bubble", "Lagoon Pearl Bubble Rise", .bubbleRise, 1, 415, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner9_crimsonvelvet_starfield", "Crimson Velvet Starfield", .starfield, 1, 250, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_sakura", "Crimson Velvet Sakura Rain", .sakuraFall, 1, 265, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_ember", "Crimson Velvet Ember Rise", .emberRise, 1, 280, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_nebula", "Crimson Velvet Nebula Waves", .nebulaWaves, 1, 295, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_aurora", "Crimson Velvet Aurora Curtain", .auroraCurtain, 1, 310, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_rain", "Crimson Velvet Rain Lines", .rainLines, 1, 325, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_petal", "Crimson Velvet Petal Swirl", .petalSwirl, 1, 340, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_galaxy", "Crimson Velvet Galaxy Spin", .galaxySpin, 1, 355, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_frost", "Crimson Velvet Frost Edge", .frostEdge, 1, 370, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_flame", "Crimson Velvet Flame Edge", .flameEdge, 1, 385, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_comet", "Crimson Velvet Comet Field", .cometField, 1, 400, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_crimsonvelvet_bubble", "Crimson Velvet Bubble Rise", .bubbleRise, 1, 415, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner9_goldenhour_starfield", "Golden Hour Starfield", .starfield, 1, 250, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_sakura", "Golden Hour Sakura Rain", .sakuraFall, 1, 265, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_ember", "Golden Hour Ember Rise", .emberRise, 1, 280, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_nebula", "Golden Hour Nebula Waves", .nebulaWaves, 1, 295, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_aurora", "Golden Hour Aurora Curtain", .auroraCurtain, 1, 310, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_rain", "Golden Hour Rain Lines", .rainLines, 1, 325, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_petal", "Golden Hour Petal Swirl", .petalSwirl, 1, 340, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_galaxy", "Golden Hour Galaxy Spin", .galaxySpin, 1, 355, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_frost", "Golden Hour Frost Edge", .frostEdge, 1, 370, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_flame", "Golden Hour Flame Edge", .flameEdge, 1, 385, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_comet", "Golden Hour Comet Field", .cometField, 1, 400, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_goldenhour_bubble", "Golden Hour Bubble Rise", .bubbleRise, 1, 415, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner9_jadeempire_starfield", "Jade Empire Starfield", .starfield, 1, 250, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_sakura", "Jade Empire Sakura Rain", .sakuraFall, 1, 265, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_ember", "Jade Empire Ember Rise", .emberRise, 1, 280, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_nebula", "Jade Empire Nebula Waves", .nebulaWaves, 1, 295, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_aurora", "Jade Empire Aurora Curtain", .auroraCurtain, 1, 310, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_rain", "Jade Empire Rain Lines", .rainLines, 1, 325, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_petal", "Jade Empire Petal Swirl", .petalSwirl, 1, 340, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_galaxy", "Jade Empire Galaxy Spin", .galaxySpin, 1, 355, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_frost", "Jade Empire Frost Edge", .frostEdge, 1, 370, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_flame", "Jade Empire Flame Edge", .flameEdge, 1, 385, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_comet", "Jade Empire Comet Field", .cometField, 1, 400, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_jadeempire_bubble", "Jade Empire Bubble Rise", .bubbleRise, 1, 415, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner9_indigowave_starfield", "Indigo Wave Starfield", .starfield, 1, 250, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_sakura", "Indigo Wave Sakura Rain", .sakuraFall, 1, 265, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_ember", "Indigo Wave Ember Rise", .emberRise, 1, 280, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_nebula", "Indigo Wave Nebula Waves", .nebulaWaves, 1, 295, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_aurora", "Indigo Wave Aurora Curtain", .auroraCurtain, 1, 310, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_rain", "Indigo Wave Rain Lines", .rainLines, 1, 325, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_petal", "Indigo Wave Petal Swirl", .petalSwirl, 1, 340, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_galaxy", "Indigo Wave Galaxy Spin", .galaxySpin, 1, 355, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_frost", "Indigo Wave Frost Edge", .frostEdge, 1, 370, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_flame", "Indigo Wave Flame Edge", .flameEdge, 1, 385, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_comet", "Indigo Wave Comet Field", .cometField, 1, 400, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_indigowave_bubble", "Indigo Wave Bubble Rise", .bubbleRise, 1, 415, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner9_solarflare_starfield", "Solar Flare Starfield", .starfield, 2, 520, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_sakura", "Solar Flare Sakura Rain", .sakuraFall, 2, 545, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_ember", "Solar Flare Ember Rise", .emberRise, 2, 570, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_nebula", "Solar Flare Nebula Waves", .nebulaWaves, 2, 595, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_aurora", "Solar Flare Aurora Curtain", .auroraCurtain, 2, 620, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_rain", "Solar Flare Rain Lines", .rainLines, 2, 645, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_petal", "Solar Flare Petal Swirl", .petalSwirl, 2, 670, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_galaxy", "Solar Flare Galaxy Spin", .galaxySpin, 2, 695, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_frost", "Solar Flare Frost Edge", .frostEdge, 2, 720, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_flame", "Solar Flare Flame Edge", .flameEdge, 2, 745, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_comet", "Solar Flare Comet Field", .cometField, 2, 770, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_solarflare_bubble", "Solar Flare Bubble Rise", .bubbleRise, 2, 795, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner9_auroracrown_starfield", "Aurora Crown Starfield", .starfield, 2, 520, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_sakura", "Aurora Crown Sakura Rain", .sakuraFall, 2, 545, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_ember", "Aurora Crown Ember Rise", .emberRise, 2, 570, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_nebula", "Aurora Crown Nebula Waves", .nebulaWaves, 2, 595, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_aurora", "Aurora Crown Aurora Curtain", .auroraCurtain, 2, 620, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_rain", "Aurora Crown Rain Lines", .rainLines, 2, 645, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_petal", "Aurora Crown Petal Swirl", .petalSwirl, 2, 670, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_galaxy", "Aurora Crown Galaxy Spin", .galaxySpin, 2, 695, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_frost", "Aurora Crown Frost Edge", .frostEdge, 2, 720, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_flame", "Aurora Crown Flame Edge", .flameEdge, 2, 745, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_comet", "Aurora Crown Comet Field", .cometField, 2, 770, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_auroracrown_bubble", "Aurora Crown Bubble Rise", .bubbleRise, 2, 795, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner9_midnightvelvet_starfield", "Midnight Velvet Starfield", .starfield, 2, 520, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_sakura", "Midnight Velvet Sakura Rain", .sakuraFall, 2, 545, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_ember", "Midnight Velvet Ember Rise", .emberRise, 2, 570, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_nebula", "Midnight Velvet Nebula Waves", .nebulaWaves, 2, 595, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_aurora", "Midnight Velvet Aurora Curtain", .auroraCurtain, 2, 620, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_rain", "Midnight Velvet Rain Lines", .rainLines, 2, 645, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_petal", "Midnight Velvet Petal Swirl", .petalSwirl, 2, 670, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_galaxy", "Midnight Velvet Galaxy Spin", .galaxySpin, 2, 695, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_frost", "Midnight Velvet Frost Edge", .frostEdge, 2, 720, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_flame", "Midnight Velvet Flame Edge", .flameEdge, 2, 745, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_comet", "Midnight Velvet Comet Field", .cometField, 2, 770, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_midnightvelvet_bubble", "Midnight Velvet Bubble Rise", .bubbleRise, 2, 795, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner9_plasmaheart_starfield", "Plasma Heart Starfield", .starfield, 2, 520, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_sakura", "Plasma Heart Sakura Rain", .sakuraFall, 2, 545, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_ember", "Plasma Heart Ember Rise", .emberRise, 2, 570, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_nebula", "Plasma Heart Nebula Waves", .nebulaWaves, 2, 595, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_aurora", "Plasma Heart Aurora Curtain", .auroraCurtain, 2, 620, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_rain", "Plasma Heart Rain Lines", .rainLines, 2, 645, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_petal", "Plasma Heart Petal Swirl", .petalSwirl, 2, 670, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_galaxy", "Plasma Heart Galaxy Spin", .galaxySpin, 2, 695, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_frost", "Plasma Heart Frost Edge", .frostEdge, 2, 720, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_flame", "Plasma Heart Flame Edge", .flameEdge, 2, 745, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_comet", "Plasma Heart Comet Field", .cometField, 2, 770, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_plasmaheart_bubble", "Plasma Heart Bubble Rise", .bubbleRise, 2, 795, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner9_glacierking_starfield", "Glacier King Starfield", .starfield, 2, 520, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_sakura", "Glacier King Sakura Rain", .sakuraFall, 2, 545, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_ember", "Glacier King Ember Rise", .emberRise, 2, 570, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_nebula", "Glacier King Nebula Waves", .nebulaWaves, 2, 595, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_aurora", "Glacier King Aurora Curtain", .auroraCurtain, 2, 620, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_rain", "Glacier King Rain Lines", .rainLines, 2, 645, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_petal", "Glacier King Petal Swirl", .petalSwirl, 2, 670, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_galaxy", "Glacier King Galaxy Spin", .galaxySpin, 2, 695, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_frost", "Glacier King Frost Edge", .frostEdge, 2, 720, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_flame", "Glacier King Flame Edge", .flameEdge, 2, 745, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_comet", "Glacier King Comet Field", .cometField, 2, 770, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_glacierking_bubble", "Glacier King Bubble Rise", .bubbleRise, 2, 795, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner9_phoenixash_starfield", "Phoenix Ash Starfield", .starfield, 2, 520, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_sakura", "Phoenix Ash Sakura Rain", .sakuraFall, 2, 545, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_ember", "Phoenix Ash Ember Rise", .emberRise, 2, 570, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_nebula", "Phoenix Ash Nebula Waves", .nebulaWaves, 2, 595, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_aurora", "Phoenix Ash Aurora Curtain", .auroraCurtain, 2, 620, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_rain", "Phoenix Ash Rain Lines", .rainLines, 2, 645, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_petal", "Phoenix Ash Petal Swirl", .petalSwirl, 2, 670, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_galaxy", "Phoenix Ash Galaxy Spin", .galaxySpin, 2, 695, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_frost", "Phoenix Ash Frost Edge", .frostEdge, 2, 720, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_flame", "Phoenix Ash Flame Edge", .flameEdge, 2, 745, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_comet", "Phoenix Ash Comet Field", .cometField, 2, 770, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_phoenixash_bubble", "Phoenix Ash Bubble Rise", .bubbleRise, 2, 795, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner9_eclipsecrown_starfield", "Eclipse Crown Starfield", .starfield, 3, 880, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_sakura", "Eclipse Crown Sakura Rain", .sakuraFall, 3, 940, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_ember", "Eclipse Crown Ember Rise", .emberRise, 3, 1000, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_nebula", "Eclipse Crown Nebula Waves", .nebulaWaves, 3, 1060, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_aurora", "Eclipse Crown Aurora Curtain", .auroraCurtain, 3, 1120, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_rain", "Eclipse Crown Rain Lines", .rainLines, 3, 1180, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_petal", "Eclipse Crown Petal Swirl", .petalSwirl, 3, 1240, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_galaxy", "Eclipse Crown Galaxy Spin", .galaxySpin, 3, 1300, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_frost", "Eclipse Crown Frost Edge", .frostEdge, 3, 1360, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_flame", "Eclipse Crown Flame Edge", .flameEdge, 3, 1420, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_comet", "Eclipse Crown Comet Field", .cometField, 3, 1480, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_eclipsecrown_bubble", "Eclipse Crown Bubble Rise", .bubbleRise, 3, 1540, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner9_voidmonarch_starfield", "Void Monarch Starfield", .starfield, 3, 880, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_sakura", "Void Monarch Sakura Rain", .sakuraFall, 3, 940, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_ember", "Void Monarch Ember Rise", .emberRise, 3, 1000, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_nebula", "Void Monarch Nebula Waves", .nebulaWaves, 3, 1060, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_aurora", "Void Monarch Aurora Curtain", .auroraCurtain, 3, 1120, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_rain", "Void Monarch Rain Lines", .rainLines, 3, 1180, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_petal", "Void Monarch Petal Swirl", .petalSwirl, 3, 1240, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_galaxy", "Void Monarch Galaxy Spin", .galaxySpin, 3, 1300, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_frost", "Void Monarch Frost Edge", .frostEdge, 3, 1360, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_flame", "Void Monarch Flame Edge", .flameEdge, 3, 1420, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_comet", "Void Monarch Comet Field", .cometField, 3, 1480, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_voidmonarch_bubble", "Void Monarch Bubble Rise", .bubbleRise, 3, 1540, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner9_starforge_starfield", "Starforge Starfield", .starfield, 3, 880, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_sakura", "Starforge Sakura Rain", .sakuraFall, 3, 940, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_ember", "Starforge Ember Rise", .emberRise, 3, 1000, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_nebula", "Starforge Nebula Waves", .nebulaWaves, 3, 1060, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_aurora", "Starforge Aurora Curtain", .auroraCurtain, 3, 1120, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_rain", "Starforge Rain Lines", .rainLines, 3, 1180, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_petal", "Starforge Petal Swirl", .petalSwirl, 3, 1240, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_galaxy", "Starforge Galaxy Spin", .galaxySpin, 3, 1300, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_frost", "Starforge Frost Edge", .frostEdge, 3, 1360, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_flame", "Starforge Flame Edge", .flameEdge, 3, 1420, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_comet", "Starforge Comet Field", .cometField, 3, 1480, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_starforge_bubble", "Starforge Bubble Rise", .bubbleRise, 3, 1540, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner9_omegadawn_starfield", "Omega Dawn Starfield", .starfield, 3, 880, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_sakura", "Omega Dawn Sakura Rain", .sakuraFall, 3, 940, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_ember", "Omega Dawn Ember Rise", .emberRise, 3, 1000, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_nebula", "Omega Dawn Nebula Waves", .nebulaWaves, 3, 1060, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_aurora", "Omega Dawn Aurora Curtain", .auroraCurtain, 3, 1120, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_rain", "Omega Dawn Rain Lines", .rainLines, 3, 1180, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_petal", "Omega Dawn Petal Swirl", .petalSwirl, 3, 1240, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_galaxy", "Omega Dawn Galaxy Spin", .galaxySpin, 3, 1300, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_frost", "Omega Dawn Frost Edge", .frostEdge, 3, 1360, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_flame", "Omega Dawn Flame Edge", .flameEdge, 3, 1420, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_comet", "Omega Dawn Comet Field", .cometField, 3, 1480, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner9_omegadawn_bubble", "Omega Dawn Bubble Rise", .bubbleRise, 3, 1540, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        // ---- 11.0.0 PRISM: 120 premium banner dekoracio (20 paletta x 6 uj stilus) ----
        d("banner11_emberglass_clouds", "Ember Glass Nebula Clouds", .nebulaClouds, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner11_emberglass_starfall", "Ember Glass Starfall Rain", .starfallRain, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner11_emberglass_storm", "Ember Glass Sakura Storm", .sakuraStorm, 0, 80, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner11_emberglass_phoenix", "Ember Glass Phoenix Embers", .phoenixEmbers, 0, 120, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner11_emberglass_crystalrain", "Ember Glass Crystal Rain", .crystalRain, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner11_emberglass_moon", "Ember Glass Moon Clouds", .moonClouds, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("banner11_oceanmist_clouds", "Ocean Mist Nebula Clouds", .nebulaClouds, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner11_oceanmist_starfall", "Ocean Mist Starfall Rain", .starfallRain, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner11_oceanmist_storm", "Ocean Mist Sakura Storm", .sakuraStorm, 0, 80, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner11_oceanmist_phoenix", "Ocean Mist Phoenix Embers", .phoenixEmbers, 0, 120, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner11_oceanmist_crystalrain", "Ocean Mist Crystal Rain", .crystalRain, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner11_oceanmist_moon", "Ocean Mist Moon Clouds", .moonClouds, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("banner11_sakurasilk_clouds", "Sakura Silk Nebula Clouds", .nebulaClouds, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner11_sakurasilk_starfall", "Sakura Silk Starfall Rain", .starfallRain, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner11_sakurasilk_storm", "Sakura Silk Sakura Storm", .sakuraStorm, 0, 80, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner11_sakurasilk_phoenix", "Sakura Silk Phoenix Embers", .phoenixEmbers, 0, 120, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner11_sakurasilk_crystalrain", "Sakura Silk Crystal Rain", .crystalRain, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner11_sakurasilk_moon", "Sakura Silk Moon Clouds", .moonClouds, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("banner11_mintmeadow_clouds", "Mint Meadow Nebula Clouds", .nebulaClouds, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner11_mintmeadow_starfall", "Mint Meadow Starfall Rain", .starfallRain, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner11_mintmeadow_storm", "Mint Meadow Sakura Storm", .sakuraStorm, 0, 80, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner11_mintmeadow_phoenix", "Mint Meadow Phoenix Embers", .phoenixEmbers, 0, 120, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner11_mintmeadow_crystalrain", "Mint Meadow Crystal Rain", .crystalRain, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner11_mintmeadow_moon", "Mint Meadow Moon Clouds", .moonClouds, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("banner11_nebuladrift_clouds", "Nebula Drift Nebula Clouds", .nebulaClouds, 1, 250, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner11_nebuladrift_starfall", "Nebula Drift Starfall Rain", .starfallRain, 1, 265, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner11_nebuladrift_storm", "Nebula Drift Sakura Storm", .sakuraStorm, 1, 280, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner11_nebuladrift_phoenix", "Nebula Drift Phoenix Embers", .phoenixEmbers, 1, 295, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner11_nebuladrift_crystalrain", "Nebula Drift Crystal Rain", .crystalRain, 1, 310, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner11_nebuladrift_moon", "Nebula Drift Moon Clouds", .moonClouds, 1, 325, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("banner11_lagoonpearl_clouds", "Lagoon Pearl Nebula Clouds", .nebulaClouds, 1, 250, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner11_lagoonpearl_starfall", "Lagoon Pearl Starfall Rain", .starfallRain, 1, 265, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner11_lagoonpearl_storm", "Lagoon Pearl Sakura Storm", .sakuraStorm, 1, 280, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner11_lagoonpearl_phoenix", "Lagoon Pearl Phoenix Embers", .phoenixEmbers, 1, 295, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner11_lagoonpearl_crystalrain", "Lagoon Pearl Crystal Rain", .crystalRain, 1, 310, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner11_lagoonpearl_moon", "Lagoon Pearl Moon Clouds", .moonClouds, 1, 325, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("banner11_crimsonvelvet_clouds", "Crimson Velvet Nebula Clouds", .nebulaClouds, 1, 250, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner11_crimsonvelvet_starfall", "Crimson Velvet Starfall Rain", .starfallRain, 1, 265, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner11_crimsonvelvet_storm", "Crimson Velvet Sakura Storm", .sakuraStorm, 1, 280, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner11_crimsonvelvet_phoenix", "Crimson Velvet Phoenix Embers", .phoenixEmbers, 1, 295, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner11_crimsonvelvet_crystalrain", "Crimson Velvet Crystal Rain", .crystalRain, 1, 310, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner11_crimsonvelvet_moon", "Crimson Velvet Moon Clouds", .moonClouds, 1, 325, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("banner11_goldenhour_clouds", "Golden Hour Nebula Clouds", .nebulaClouds, 1, 250, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner11_goldenhour_starfall", "Golden Hour Starfall Rain", .starfallRain, 1, 265, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner11_goldenhour_storm", "Golden Hour Sakura Storm", .sakuraStorm, 1, 280, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner11_goldenhour_phoenix", "Golden Hour Phoenix Embers", .phoenixEmbers, 1, 295, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner11_goldenhour_crystalrain", "Golden Hour Crystal Rain", .crystalRain, 1, 310, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner11_goldenhour_moon", "Golden Hour Moon Clouds", .moonClouds, 1, 325, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("banner11_jadeempire_clouds", "Jade Empire Nebula Clouds", .nebulaClouds, 1, 250, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner11_jadeempire_starfall", "Jade Empire Starfall Rain", .starfallRain, 1, 265, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner11_jadeempire_storm", "Jade Empire Sakura Storm", .sakuraStorm, 1, 280, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner11_jadeempire_phoenix", "Jade Empire Phoenix Embers", .phoenixEmbers, 1, 295, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner11_jadeempire_crystalrain", "Jade Empire Crystal Rain", .crystalRain, 1, 310, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner11_jadeempire_moon", "Jade Empire Moon Clouds", .moonClouds, 1, 325, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("banner11_indigowave_clouds", "Indigo Wave Nebula Clouds", .nebulaClouds, 1, 250, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner11_indigowave_starfall", "Indigo Wave Starfall Rain", .starfallRain, 1, 265, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner11_indigowave_storm", "Indigo Wave Sakura Storm", .sakuraStorm, 1, 280, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner11_indigowave_phoenix", "Indigo Wave Phoenix Embers", .phoenixEmbers, 1, 295, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner11_indigowave_crystalrain", "Indigo Wave Crystal Rain", .crystalRain, 1, 310, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner11_indigowave_moon", "Indigo Wave Moon Clouds", .moonClouds, 1, 325, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("banner11_solarflare_clouds", "Solar Flare Nebula Clouds", .nebulaClouds, 2, 520, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner11_solarflare_starfall", "Solar Flare Starfall Rain", .starfallRain, 2, 545, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner11_solarflare_storm", "Solar Flare Sakura Storm", .sakuraStorm, 2, 570, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner11_solarflare_phoenix", "Solar Flare Phoenix Embers", .phoenixEmbers, 2, 595, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner11_solarflare_crystalrain", "Solar Flare Crystal Rain", .crystalRain, 2, 620, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner11_solarflare_moon", "Solar Flare Moon Clouds", .moonClouds, 2, 645, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("banner11_auroracrown_clouds", "Aurora Crown Nebula Clouds", .nebulaClouds, 2, 520, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner11_auroracrown_starfall", "Aurora Crown Starfall Rain", .starfallRain, 2, 545, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner11_auroracrown_storm", "Aurora Crown Sakura Storm", .sakuraStorm, 2, 570, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner11_auroracrown_phoenix", "Aurora Crown Phoenix Embers", .phoenixEmbers, 2, 595, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner11_auroracrown_crystalrain", "Aurora Crown Crystal Rain", .crystalRain, 2, 620, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner11_auroracrown_moon", "Aurora Crown Moon Clouds", .moonClouds, 2, 645, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("banner11_midnightvelvet_clouds", "Midnight Velvet Nebula Clouds", .nebulaClouds, 2, 520, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner11_midnightvelvet_starfall", "Midnight Velvet Starfall Rain", .starfallRain, 2, 545, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner11_midnightvelvet_storm", "Midnight Velvet Sakura Storm", .sakuraStorm, 2, 570, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner11_midnightvelvet_phoenix", "Midnight Velvet Phoenix Embers", .phoenixEmbers, 2, 595, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner11_midnightvelvet_crystalrain", "Midnight Velvet Crystal Rain", .crystalRain, 2, 620, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner11_midnightvelvet_moon", "Midnight Velvet Moon Clouds", .moonClouds, 2, 645, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("banner11_plasmaheart_clouds", "Plasma Heart Nebula Clouds", .nebulaClouds, 2, 520, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner11_plasmaheart_starfall", "Plasma Heart Starfall Rain", .starfallRain, 2, 545, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner11_plasmaheart_storm", "Plasma Heart Sakura Storm", .sakuraStorm, 2, 570, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner11_plasmaheart_phoenix", "Plasma Heart Phoenix Embers", .phoenixEmbers, 2, 595, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner11_plasmaheart_crystalrain", "Plasma Heart Crystal Rain", .crystalRain, 2, 620, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner11_plasmaheart_moon", "Plasma Heart Moon Clouds", .moonClouds, 2, 645, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("banner11_glacierking_clouds", "Glacier King Nebula Clouds", .nebulaClouds, 2, 520, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner11_glacierking_starfall", "Glacier King Starfall Rain", .starfallRain, 2, 545, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner11_glacierking_storm", "Glacier King Sakura Storm", .sakuraStorm, 2, 570, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner11_glacierking_phoenix", "Glacier King Phoenix Embers", .phoenixEmbers, 2, 595, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner11_glacierking_crystalrain", "Glacier King Crystal Rain", .crystalRain, 2, 620, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner11_glacierking_moon", "Glacier King Moon Clouds", .moonClouds, 2, 645, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("banner11_phoenixash_clouds", "Phoenix Ash Nebula Clouds", .nebulaClouds, 2, 520, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner11_phoenixash_starfall", "Phoenix Ash Starfall Rain", .starfallRain, 2, 545, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner11_phoenixash_storm", "Phoenix Ash Sakura Storm", .sakuraStorm, 2, 570, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner11_phoenixash_phoenix", "Phoenix Ash Phoenix Embers", .phoenixEmbers, 2, 595, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner11_phoenixash_crystalrain", "Phoenix Ash Crystal Rain", .crystalRain, 2, 620, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner11_phoenixash_moon", "Phoenix Ash Moon Clouds", .moonClouds, 2, 645, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("banner11_eclipsecrown_clouds", "Eclipse Crown Nebula Clouds", .nebulaClouds, 3, 880, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner11_eclipsecrown_starfall", "Eclipse Crown Starfall Rain", .starfallRain, 3, 940, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner11_eclipsecrown_storm", "Eclipse Crown Sakura Storm", .sakuraStorm, 3, 1000, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner11_eclipsecrown_phoenix", "Eclipse Crown Phoenix Embers", .phoenixEmbers, 3, 1060, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner11_eclipsecrown_crystalrain", "Eclipse Crown Crystal Rain", .crystalRain, 3, 1120, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner11_eclipsecrown_moon", "Eclipse Crown Moon Clouds", .moonClouds, 3, 1180, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("banner11_voidmonarch_clouds", "Void Monarch Nebula Clouds", .nebulaClouds, 3, 880, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner11_voidmonarch_starfall", "Void Monarch Starfall Rain", .starfallRain, 3, 940, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner11_voidmonarch_storm", "Void Monarch Sakura Storm", .sakuraStorm, 3, 1000, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner11_voidmonarch_phoenix", "Void Monarch Phoenix Embers", .phoenixEmbers, 3, 1060, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner11_voidmonarch_crystalrain", "Void Monarch Crystal Rain", .crystalRain, 3, 1120, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner11_voidmonarch_moon", "Void Monarch Moon Clouds", .moonClouds, 3, 1180, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("banner11_starforge_clouds", "Starforge Nebula Clouds", .nebulaClouds, 3, 880, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner11_starforge_starfall", "Starforge Starfall Rain", .starfallRain, 3, 940, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner11_starforge_storm", "Starforge Sakura Storm", .sakuraStorm, 3, 1000, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner11_starforge_phoenix", "Starforge Phoenix Embers", .phoenixEmbers, 3, 1060, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner11_starforge_crystalrain", "Starforge Crystal Rain", .crystalRain, 3, 1120, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner11_starforge_moon", "Starforge Moon Clouds", .moonClouds, 3, 1180, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("banner11_omegadawn_clouds", "Omega Dawn Nebula Clouds", .nebulaClouds, 3, 880, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner11_omegadawn_starfall", "Omega Dawn Starfall Rain", .starfallRain, 3, 940, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner11_omegadawn_storm", "Omega Dawn Sakura Storm", .sakuraStorm, 3, 1000, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner11_omegadawn_phoenix", "Omega Dawn Phoenix Embers", .phoenixEmbers, 3, 1060, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner11_omegadawn_crystalrain", "Omega Dawn Crystal Rain", .crystalRain, 3, 1120, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("banner11_omegadawn_moon", "Omega Dawn Moon Clouds", .moonClouds, 3, 1180, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        // ---- Level milestone kulonlegessegek (nem vasarolhatok) ----
        d("banner_milestone_dawn", "Dawn Chorus Banner", .auroraCurtain, 3, 0, [Color(red: 1.00, green: 0.80, blue: 0.45), Color(red: 1.00, green: 0.50, blue: 0.60)], milestoneOnly: true),
        d("banner_milestone_aurora", "Aurora Crown Banner", .auroraCurtain, 3, 0, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], milestoneOnly: true),
        d("banner_milestone_galaxy", "Galaxy Heart Banner", .galaxySpin, 3, 0, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], milestoneOnly: true),
        d("banner_milestone_omega", "Omega Dawn Banner", .nebulaWaves, 3, 0, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], milestoneOnly: true),
    ]
}

/// Rajzolo a banner-dekoraciokhoz: szeles, lapos feluletre optimalizalva.
struct BannerDecorationArt10: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let decoration: CortexBannerDecoration
    var animated = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var motion = MotionSettings.shared

    private var still: Bool { !animated || reduceMotion || !motion.cardTilt }
    private var c1: Color { decoration.primary }
    private var c2: Color { decoration.secondary }

    var body: some View {
        TimelineView(.animation(minimumInterval: still ? 1 : 1.0 / 24.0, paused: still)) { timeline in
            let t = still ? 12.0 : timeline.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                art(size: geo.size, t: t)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func seed(_ i: Int, _ salt: Int) -> Double {
        let v = sin(Double(i) * 127.1 + Double(salt) * 311.7) * 43758.5453
        return v - floor(v)
    }

    @ViewBuilder private func art(size: CGSize, t: Double) -> some View {
        switch decoration.style {
        case .starfield: starfield(size, t)
        case .sakuraFall: sakura(size, t)
        case .emberRise: embers(size, t)
        case .nebulaWaves: nebula(size, t)
        case .auroraCurtain: aurora(size, t)
        case .rainLines: rain(size, t)
        case .petalSwirl: swirl(size, t)
        case .galaxySpin: galaxy(size, t)
        case .frostEdge: frost(size, t)
        case .flameEdge: flames(size, t)
        case .cometField: comets(size, t)
        case .bubbleRise: bubbles(size, t)
        case .nebulaClouds: nebulaClouds(size, t)
        case .starfallRain: starfallRain(size, t)
        case .sakuraStorm: sakuraStorm(size, t)
        case .phoenixEmbers: phoenixEmbers(size, t)
        case .crystalRain: crystalRain(size, t)
        case .moonClouds: moonClouds(size, t)
        }
    }


    // MARK: - 11.0.0 PRISM premium styles (reteges melyseg + feny)

    private func nebulaCloudBlob(_ i: Int, _ size: CGSize, _ t: Double) -> some View {
        let bx = seed(i, 11) * Double(size.width)
        let by = seed(i, 12) * Double(size.height)
        let wdt: CGFloat = 120 + CGFloat(seed(i, 13)) * 190
        let driftX: CGFloat = CGFloat(sin(t * (0.16 + seed(i, 14) * 0.1) + Double(i) * 1.9)) * 26
        let driftY: CGFloat = CGFloat(cos(t * (0.13 + seed(i, 15) * 0.08) + Double(i) * 2.6)) * 12
        let even = i % 2 == 0
        let fillColor: Color = even ? c1.opacity(0.20) : c2.opacity(0.17)
        let glowColor: Color = even ? c1 : c2
        return Ellipse().fill(fillColor)
            .frame(width: wdt, height: wdt * 0.42)
            .position(x: CGFloat(bx) + driftX, y: CGFloat(by) + driftY)
            .shadow(color: glowColor, radius: 46)
    }

    private func nebulaClouds(_ size: CGSize, _ t: Double) -> some View {
        ZStack {
            ForEach(0..<7, id: \.self) { i in nebulaCloudBlob(i, size, t) }
            ForEach(0..<26, id: \.self) { i in
                let x = CGFloat(seed(i, 1)) * size.width
                let y = CGFloat(seed(i, 2)) * size.height
                let r: CGFloat = 0.8 + CGFloat(seed(i, 3)) * 1.6
                Circle().fill(Color.white)
                    .frame(width: r, height: r)
                    .position(x: x, y: y)
                    .opacity(0.25 + 0.6 * abs(sin(t * 1.2 + Double(i) * 1.8)))
            }
        }
    }

    private func starfallStreak(_ i: Int, _ size: CGSize, _ t: Double) -> some View {
        let layer = i % 3
        let speed = (90.0 + seed(i, 4) * 60.0) * (0.55 + Double(layer) * 0.5)
        let span = Double(size.width) + 160
        let x = fmod(seed(i, 1) * span + t * speed, span) - 80
        let y = seed(i, 2) * Double(size.height) * 0.85 + fmod(x, 90.0) * 0.42
        let len: CGFloat = 22 + CGFloat(layer) * 20 + CGFloat(seed(i, 3)) * 16
        let headA: Double = 0.35 + Double(layer) * 0.28
        let grad = LinearGradient(colors: [Color.white.opacity(headA), c2.opacity(0.05)], startPoint: .leading, endPoint: .trailing)
        let glow: Color = layer == 2 ? c2.opacity(0.8) : c2.opacity(0.3)
        let glowR: CGFloat = layer == 2 ? 5 : 2
        let hgt: CGFloat = 1 + CGFloat(layer) * 0.9
        return Capsule().fill(grad)
            .frame(width: len, height: hgt)
            .position(x: CGFloat(x), y: CGFloat(y))
            .rotationEffect(.degrees(24))
            .shadow(color: glow, radius: glowR)
    }

    private func starfallRain(_ size: CGSize, _ t: Double) -> some View {
        ZStack {
            ForEach(0..<48, id: \.self) { i in starfallStreak(i, size, t) }
        }
    }

    private func sakuraPetal(_ i: Int, _ size: CGSize, _ t: Double, _ gust: Double) -> some View {
        let layer = i % 3
        let speed = (14.0 + seed(i, 4) * 18.0) * (0.5 + Double(layer) * 0.55)
        let span = Double(size.height) + 30
        let y = fmod(seed(i, 2) * span + t * speed, span) - 15
        let x = seed(i, 1) * Double(size.width) + sin(t * (0.8 + Double(layer) * 0.3) + Double(i) * 1.7) * (10 + Double(layer) * 7) + gust * (0.4 + Double(layer) * 0.3)
        let petalW: CGFloat = 5 + CGFloat(layer) * 3.5 + CGFloat(seed(i, 5)) * 3
        let alpha: Double = 0.35 + Double(layer) * 0.25
        let rot: Double = seed(i, 6) * 360 + t * (24 + Double(layer) * 22 + seed(i, 7) * 30)
        let grad = LinearGradient(colors: [c1, c2], startPoint: .topLeading, endPoint: .bottomTrailing)
        let glow: Color = layer == 2 ? c1.opacity(0.5) : Color.clear
        let glowR: CGFloat = layer == 2 ? 5 : 0
        return RoundedRectangle(cornerRadius: 5)
            .fill(grad)
            .frame(width: petalW, height: petalW * 0.62)
            .position(x: CGFloat(x), y: CGFloat(y))
            .rotationEffect(.degrees(rot))
            .opacity(alpha)
            .shadow(color: glow, radius: glowR)
    }

    private func sakuraStorm(_ size: CGSize, _ t: Double) -> some View {
        let gust = sin(t * 0.23) * 22
        return ZStack {
            ForEach(0..<30, id: \.self) { i in sakuraPetal(i, size, t, gust) }
        }
    }

    private func phoenixEmber(_ i: Int, _ size: CGSize, _ t: Double) -> some View {
        let layer = i % 3
        let speed = (16.0 + seed(i, 4) * 22.0) * (0.5 + Double(layer) * 0.6)
        let span = Double(size.height) + 24
        let y = Double(size.height) - fmod(seed(i, 2) * span + t * speed, span) + 10
        let x = seed(i, 1) * Double(size.width) + sin(t * (1.1 + Double(layer) * 0.4) + Double(i) * 1.4) * (6 + Double(layer) * 5)
        let r: CGFloat = 1 + CGFloat(layer) * 1.6 + CGFloat(seed(i, 3)) * 1.8
        let flick = 0.4 + 0.6 * abs(sin(t * (1.8 + Double(layer) * 0.7) + Double(i) * 2.3))
        let emberColor: Color = layer == 2 ? c2 : c1
        let glowR: CGFloat = layer == 2 ? 7 : 3
        let alpha: Double = flick * (0.45 + Double(layer) * 0.22)
        return Circle().fill(emberColor)
            .frame(width: r * 2, height: r * 2)
            .position(x: CGFloat(x), y: CGFloat(y))
            .opacity(alpha)
            .shadow(color: c1, radius: glowR)
    }

    private func phoenixEmbers(_ size: CGSize, _ t: Double) -> some View {
        let baseAlpha: Double = 0.30 + 0.10 * sin(t * 1.4)
        let baseGrad = LinearGradient(colors: [Color.clear, c1.opacity(baseAlpha)], startPoint: .top, endPoint: .bottom)
        let glow: some View = baseGrad.frame(height: size.height * 0.55)
        return ZStack(alignment: .bottom) {
            glow
            ForEach(0..<34, id: \.self) { i in phoenixEmber(i, size, t) }
        }
        .frame(height: size.height)
    }

    private func crystalRain(_ size: CGSize, _ t: Double) -> some View {
        ZStack {
            ForEach(0..<26, id: \.self) { i in
                let speed = 26.0 + seed(i, 4) * 30.0
                let span = Double(size.height) + 30
                let y = fmod(seed(i, 2) * span + t * speed, span) - 15
                let x = seed(i, 1) * Double(size.width) + sin(t * 0.7 + Double(i) * 2.0) * 9
                let s: CGFloat = 4 + CGFloat(seed(i, 3)) * 7
                let glint = abs(sin(t * 1.5 + Double(i) * 2.9))
                Rectangle()
                    .fill(LinearGradient(colors: [c1, c2], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: s, height: s * 1.5)
                    .position(x: CGFloat(x), y: CGFloat(y))
                    .rotationEffect(.degrees(45 + seed(i, 5) * 40 + t * (8 + seed(i, 6) * 14)))
                    .opacity(0.35 + glint * 0.55)
                    .shadow(color: c2, radius: glint > 0.85 ? 6 : 2)
            }
        }
    }

    private func moonClouds(_ size: CGSize, _ t: Double) -> some View {
        let moonX = Double(size.width) * 0.74, moonY = Double(size.height) * 0.34
        return ZStack {
            ForEach(0..<24, id: \.self) { i in
                let x = CGFloat(seed(i, 1)) * size.width
                let y = CGFloat(seed(i, 2)) * size.height * 0.7
                let r: CGFloat = 0.8 + CGFloat(seed(i, 3)) * 1.4
                Circle().fill(Color.white)
                    .frame(width: r, height: r)
                    .position(x: x, y: y)
                    .opacity(0.2 + 0.5 * abs(sin(t * 1.1 + Double(i) * 1.9)))
            }
            Circle().fill(c2.opacity(0.30)).frame(width: 74, height: 74)
                .position(x: CGFloat(moonX), y: CGFloat(moonY))
                .shadow(color: c2, radius: 30)
            Circle().fill(LinearGradient(colors: [Color.white, c2], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 34, height: 34)
                .position(x: CGFloat(moonX), y: CGFloat(moonY))
                .shadow(color: c2.opacity(0.8), radius: 14)
            ForEach(0..<9, id: \.self) { i in
                let bank = i % 3
                let speed = 6.0 + Double(bank) * 5.0 + seed(i, 4) * 5.0
                let span = Double(size.width) + 320
                let x = fmod(seed(i, 1) * span + t * speed, span) - 160
                let y = Double(size.height) * (0.30 + Double(bank) * 0.18) + seed(i, 2) * 14
                let wdt: CGFloat = 130 + CGFloat(seed(i, 3)) * 130
                Ellipse().fill(Color.white.opacity(0.07 + Double(bank) * 0.035))
                    .frame(width: wdt, height: wdt * 0.26)
                    .position(x: CGFloat(x), y: CGFloat(y))
                    .shadow(color: c1, radius: 22)
            }
        }
    }

    private func starfield(_ size: CGSize, _ t: Double) -> some View {
        ZStack {
            ForEach(0..<36, id: \.self) { i in
                let x = CGFloat(seed(i, 1)) * size.width
                let y = CGFloat(seed(i, 2)) * size.height
                let r: CGFloat = 1.1 + CGFloat(seed(i, 3)) * 2.2
                Circle().fill(i % 3 == 0 ? c2 : Color.white)
                    .frame(width: r, height: r)
                    .position(x: x, y: y)
                    .opacity(0.3 + 0.7 * abs(sin(t * 1.4 + Double(i) * 1.7)))
                    .shadow(color: c1.opacity(0.8), radius: 3)
                if i % 3 == 0 {
                    Capsule().fill(Color.white.opacity(0.85)).frame(width: r * 5, height: 1.2).position(x: x, y: y)
                    Capsule().fill(Color.white.opacity(0.85)).frame(width: r * 5, height: 1.2).position(x: x, y: y).rotationEffect(.degrees(90))
                }
            }
        }
    }

    private func sakura(_ size: CGSize, _ t: Double) -> some View {
        ZStack {
            ForEach(0..<14, id: \.self) { i in
                let speed = 16.0 + seed(i, 4) * 26.0
                let span = Double(size.height) + 24
                let y = fmod(seed(i, 2) * span + t * speed, span) - 12
                let x = seed(i, 1) * Double(size.width) + sin(t * 0.9 + Double(i) * 2.1) * 12
                RoundedRectangle(cornerRadius: 4)
                    .fill(LinearGradient(colors: [c1, c2], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 9, height: 6)
                    .position(x: CGFloat(x), y: CGFloat(y))
                    .rotationEffect(.degrees(seed(i, 5) * 360 + t * (30 + seed(i, 6) * 50)))
                    .opacity(0.75)
            }
        }
    }

    private func embers(_ size: CGSize, _ t: Double) -> some View {
        ZStack {
            ForEach(0..<20, id: \.self) { i in
                let speed = 22.0 + seed(i, 4) * 34.0
                let span = Double(size.height) + 20
                let y = Double(size.height) - fmod(seed(i, 2) * span + t * speed, span) + 8
                let x = seed(i, 1) * Double(size.width) + sin(t * 1.3 + Double(i)) * 8
                let r = 1.5 + seed(i, 3) * 2.6
                Circle().fill(i % 2 == 0 ? c1 : c2)
                    .frame(width: CGFloat(r), height: CGFloat(r))
                    .position(x: CGFloat(x), y: CGFloat(y))
                    .opacity(0.35 + 0.65 * abs(sin(t * 2.2 + Double(i) * 2.7)))
                    .shadow(color: c1, radius: 4)
            }
        }
    }

    private func nebula(_ size: CGSize, _ t: Double) -> some View {
        Canvas { context, dim in
            drawNebulaBand(context: context, dim: dim, color: c1, alpha: 0.22, baseFrac: 0.55, amp: 7, phase: t * 0.7)
            drawNebulaBand(context: context, dim: dim, color: c2, alpha: 0.30, baseFrac: 0.68, amp: 10, phase: t * 0.95 + 1.9)
            drawNebulaBand(context: context, dim: dim, color: c1, alpha: 0.16, baseFrac: 0.80, amp: 5, phase: t * 1.2 + 3.8)
        }
    }

    private func drawNebulaBand(context: GraphicsContext, dim: CGSize, color: Color, alpha: Double, baseFrac: Double, amp: Double, phase: Double) {
        var path = Path()
        let baseY: CGFloat = dim.height * CGFloat(baseFrac)
        path.move(to: CGPoint(x: -4, y: dim.height + 4))
        var x: CGFloat = -4
        while x <= dim.width + 4 {
            let y: CGFloat = baseY + CGFloat(sin(Double(x) / 46 + phase)) * CGFloat(amp)
            path.addLine(to: CGPoint(x: x, y: y))
            x += 6
        }
        path.addLine(to: CGPoint(x: dim.width + 4, y: dim.height + 4))
        path.closeSubpath()
        context.fill(path, with: .color(color.opacity(alpha)))
        context.stroke(path, with: .color(Color.white.opacity(0.16)), lineWidth: 1.2)
    }

    private func aurora(_ size: CGSize, _ t: Double) -> some View {
        Canvas { context, dim in
            for lane in 0..<5 {
                let bandWF: CGFloat = dim.width / 7
                let x0F: CGFloat = CGFloat(lane) * bandWF * 1.25 + 26 + CGFloat(sin(t * 0.45 + Double(lane) * 1.1 + 2.0)) * 18
                let rectF = CGRect(x: x0F, y: -10, width: bandWF * 0.8, height: dim.height * 0.6)
                let topFar: Color = (lane % 2 == 0 ? c2 : c1).opacity(0.35)
                let shadingFar = GraphicsContext.Shading.linearGradient(Gradient(colors: [topFar, Color.clear]), startPoint: CGPoint(x: rectF.midX, y: rectF.minY), endPoint: CGPoint(x: rectF.midX, y: rectF.maxY))
                context.fill(Path(rectF), with: shadingFar)
            }
            for lane in 0..<5 {
                let bandW: CGFloat = dim.width / 7
                let x0: CGFloat = CGFloat(lane) * bandW * 1.25 + CGFloat(sin(t * 0.6 + Double(lane) * 1.3)) * 14
                let rect = CGRect(x: x0, y: -10, width: bandW, height: dim.height * (0.75 + 0.1 * CGFloat(sin(t * 0.8 + Double(lane)))))
                let topColor: Color = lane % 2 == 0 ? c1 : c2
                let shading = GraphicsContext.Shading.linearGradient(Gradient(colors: [topColor, Color.clear]), startPoint: CGPoint(x: rect.midX, y: rect.minY), endPoint: CGPoint(x: rect.midX, y: rect.maxY))
                context.fill(Path(rect), with: shading)
            }
        }
        .opacity(0.55)
    }

    private func rain(_ size: CGSize, _ t: Double) -> some View {
        Canvas { context, dim in
            context.stroke(Path { path in
                for i in 0..<42 {
                    let span = Double(dim.height) + 40
                    let y = fmod(seed(i, 2) * span + t * (240 + seed(i, 3) * 160), span) - 20
                    let x = seed(i, 1) * Double(dim.width) + y * 0.18
                    let len = 10.0 + seed(i, 4) * 14.0
                    path.move(to: CGPoint(x: CGFloat(x), y: CGFloat(y)))
                    path.addLine(to: CGPoint(x: CGFloat(x - len * 0.18), y: CGFloat(y + len)))
                }
            }, with: .color(Color.white.opacity(0.16)), lineWidth: 1.1)
        }
        .shadow(color: c1.opacity(0.5), radius: 1)
    }

    private func swirl(_ size: CGSize, _ t: Double) -> some View {
        let cx = Double(size.width) * 0.72, cy = Double(size.height) * 0.5
        return ZStack {
            ForEach(0..<12, id: \.self) { i in
                let a = Double(i) / 12 * 2 * Double.pi + t * 0.35
                let r = 22.0 + seed(i, 3) * 20.0
                RoundedRectangle(cornerRadius: 5)
                    .fill(LinearGradient(colors: [c1, c2], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 12, height: 7)
                    .position(x: CGFloat(cx + cos(a) * r * 1.5), y: CGFloat(cy + sin(a) * r * 0.62))
                    .rotationEffect(.degrees(Double(i) * 30 + t * 26))
                    .opacity(0.8)
            }
            Circle().fill(c2).frame(width: 10, height: 10).position(x: CGFloat(cx), y: CGFloat(cy)).shadow(color: c1, radius: 10)
        }
    }

    private func galaxy(_ size: CGSize, _ t: Double) -> some View {
        let cx = Double(size.width) * 0.5, cy = Double(size.height) * 0.5
        let maxR = Double(min(size.width, size.height)) * 0.52
        return ZStack {
            Ellipse().fill(c1.opacity(0.16)).frame(width: size.width * 0.55, height: size.height * 1.5)
                .position(x: CGFloat(cx), y: CGFloat(cy)).shadow(color: c1, radius: 42)
            Ellipse().fill(c2.opacity(0.12)).frame(width: size.width * 0.34, height: size.height * 1.1)
                .position(x: CGFloat(cx - maxR * 0.7), y: CGFloat(cy + 6)).shadow(color: c2, radius: 34)
            ForEach(0..<44, id: \.self) { i in
                let frac = seed(i, 1)
                let a = frac * 5.2 * Double.pi + t * (0.5 - frac * 0.3)
                let r = frac * maxR
                let tw = 0.35 + 0.65 * abs(sin(t * 1.8 + Double(i) * 1.3))
                Circle().fill(i % 4 == 0 ? c2 : Color.white)
                    .frame(width: CGFloat(1.2 + frac * 2.4), height: CGFloat(1.2 + frac * 2.4))
                    .position(x: CGFloat(cx + cos(a) * r * 1.7), y: CGFloat(cy + sin(a) * r * 0.6))
                    .opacity(tw * (1.05 - frac * 0.55))
                    .shadow(color: c1.opacity(0.7), radius: 3)
            }
            Circle().fill(c1).frame(width: 14, height: 14).position(x: CGFloat(cx), y: CGFloat(cy)).shadow(color: c2, radius: 14)
        }
    }

    private func frost(_ size: CGSize, _ t: Double) -> some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color.white.opacity(0.5), Color.white.opacity(0.12), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: size.height * 0.62)
                .shadow(color: c1.opacity(0.6), radius: 6)
            ForEach(0..<22, id: \.self) { i in
                let x = CGFloat(seed(i, 1)) * size.width
                let y = CGFloat(seed(i, 2)) * size.height * 0.55
                Image(systemName: "sparkle")
                    .font(.system(size: 6 + CGFloat(seed(i, 3)) * 6, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.8))
                    .position(x: x, y: y)
                    .opacity(0.25 + 0.75 * abs(sin(t * 1.6 + Double(i) * 2.3)))
            }
        }
        .frame(height: size.height)
    }

    private func flames(_ size: CGSize, _ t: Double) -> some View {
        ZStack(alignment: .bottom) {
            LinearGradient(colors: [.clear, c1.opacity(0.35)], startPoint: .top, endPoint: .bottom)
                .frame(height: size.height * 0.5)
            ForEach(0..<16, id: \.self) { i in
                let x = CGFloat(seed(i, 1)) * size.width
                let flick = 0.6 + 0.4 * sin(t * 3.1 + Double(i) * 2.4)
                let h = (14 + seed(i, 3) * 30) * flick
                Capsule().fill(LinearGradient(colors: [c2, c1], startPoint: .bottom, endPoint: .top))
                    .frame(width: 5 + CGFloat(seed(i, 4)) * 5, height: CGFloat(h))
                    .position(x: x, y: CGFloat(Double(size.height) - h / 2))
                    .opacity(0.75)
                    .shadow(color: c1, radius: 5)
            }
        }
        .frame(height: size.height)
    }

    private func comets(_ size: CGSize, _ t: Double) -> some View {
        ZStack {
            ForEach(0..<8, id: \.self) { i in
                let span = Double(size.width) + 120
                let x = fmod(seed(i, 1) * span + t * (26 + seed(i, 3) * 30), span) - 60
                let y = seed(i, 2) * Double(size.height) * 0.75 + 6
                Capsule().fill(LinearGradient(colors: [Color.white, c2.opacity(0.1)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: 34 + CGFloat(seed(i, 4)) * 26, height: 2.5)
                    .position(x: CGFloat(x), y: CGFloat(y))
                    .rotationEffect(.degrees(-24))
                    .opacity(0.85)
            }
        }
    }

    private func bubbles(_ size: CGSize, _ t: Double) -> some View {
        ZStack {
            ForEach(0..<14, id: \.self) { i in
                let speed = 10.0 + seed(i, 4) * 16.0
                let span = Double(size.height) + 24
                let y = Double(size.height) - fmod(seed(i, 2) * span + t * speed, span) + 10
                let x = seed(i, 1) * Double(size.width) + sin(t * 0.8 + Double(i) * 1.7) * 10
                let r = 3.0 + seed(i, 3) * 6.0
                Circle().strokeBorder(Color.white.opacity(0.55), lineWidth: 1)
                    .frame(width: CGFloat(r * 2), height: CGFloat(r * 2))
                    .position(x: CGFloat(x), y: CGFloat(y))
                    .opacity(0.5 + 0.4 * sin(t * 1.2 + Double(i)))
            }
        }
    }
}

@MainActor final class BannerDecorationStore: ObservableObject {
    static let shared = BannerDecorationStore()
    private let defaults = UserDefaults.standard
    private static let equippedKey = "bannerDeco.equipped.v10"

    @Published private(set) var equippedId: String

    init() {
        equippedId = defaults.string(forKey: Self.equippedKey) ?? ""
    }

    var equipped: CortexBannerDecoration? {
        CortexBannerDecoration.all.first { $0.id == equippedId }
    }

    func isOwned(_ deco: CortexBannerDecoration) -> Bool {
        if deco.milestoneOnly { return CreditStore.shared.unlocked.contains(deco.id) }
        return deco.price <= 0 || CreditStore.shared.isUnlocked(deco.id)
    }

    @discardableResult func buy(_ deco: CortexBannerDecoration) -> Bool {
        guard !deco.milestoneOnly else { return false }
        if isOwned(deco) { equip(deco.id); return true }
        guard CreditStore.shared.buy(ShopItem(id: deco.id, name: deco.name, kind: "banner", price: deco.price, rarity: deco.rarity, tint: "")) else { return false }
        equip(deco.id)
        return true
    }

    func equip(_ id: String) {
        equippedId = id
        defaults.set(id, forKey: Self.equippedKey)
    }

    func unequip() { equip("") }
}

struct NativeBannerDecorationPicker: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @ObservedObject private var credits = CreditStore.shared
    @ObservedObject private var banners = BannerDecorationStore.shared
    @State private var styleFilter: BannerFxStyle?

    private var filtered: [CortexBannerDecoration] {
        guard let styleFilter else { return CortexBannerDecoration.all }
        return CortexBannerDecoration.all.filter { $0.style == styleFilter }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                headerPreview
                styleChips
                ForEach(filtered) { deco in
                    bannerRow(deco)
                }
                Text("\(filtered.count) banner decorations · \(CortexBannerDecoration.all.filter { banners.isOwned($0) }.count) owned")
                    .font(.caption).foregroundStyle(Color.cortexText.opacity(0.45))
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.bottom, 20)
            }
            .padding(16)
        }
        .background(Color.cortexBlack)
        .navigationTitle("Banner decorations")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var headerPreview: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("ON YOUR PROFILE BANNER").font(.system(size: 10, weight: .black)).tracking(1.2).foregroundStyle(Color.cortexText.opacity(0.45))
            ZStack {
                LinearGradient(colors: [Color.cortexPurple.opacity(0.55), Color.cyan.opacity(0.25), Color.cortexBlack], startPoint: .topLeading, endPoint: .bottomTrailing)
                if let deco = banners.equipped {
                    BannerDecorationArt10(decoration: deco).frame(height: 110)
                }
                VStack(spacing: 2) {
                    Text(banners.equipped?.name ?? "No banner decoration").font(.system(size: 15, weight: .black)).foregroundStyle(Color.cortexText)
                    Text(banners.equipped == nil ? "Pick one below — it animates over your banner." : "Equipped · tap another to change").font(.caption2).foregroundStyle(Color.cortexText.opacity(0.7))
                }
            }
            .frame(height: 110)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.12), lineWidth: 1))
        }
    }

    private var styleChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                chip(title: "All", active: styleFilter == nil) { styleFilter = nil }
                ForEach(BannerFxStyle.allCases) { style in
                    chip(title: style.title, active: styleFilter == style) { styleFilter = style }
                }
            }
        }
    }

    private func chip(title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.system(size: 12, weight: .bold))
                .padding(.horizontal, 13).frame(minHeight: 36)
                .background(active ? Color.cortexPurple : Color.white.opacity(0.06), in: Capsule())
                .foregroundStyle(active ? Color.cortexText : Color.cortexText.opacity(0.65))
        }.buttonStyle(.plain)
    }

    private func bannerRow(_ deco: CortexBannerDecoration) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                LinearGradient(colors: [deco.primary.opacity(0.65), deco.secondary.opacity(0.4), Color.cortexBlack], startPoint: .topLeading, endPoint: .bottomTrailing)
                BannerDecorationArt10(decoration: deco, animated: false).frame(height: 72)
            }
            .frame(height: 72)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(deco.rarityColor.opacity(0.35), lineWidth: 1))
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(deco.name).font(.system(size: 13, weight: .bold)).lineLimit(1)
                    Text("\(deco.style.title) · \(deco.rarityName)").font(.caption2).foregroundStyle(deco.rarityColor)
                }
                Spacer()
                actionButton(deco)
            }
        }
        .padding(10)
        .background(Color.cortexPanel, in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder private func actionButton(_ deco: CortexBannerDecoration) -> some View {
        let owned = banners.isOwned(deco)
        let worn = banners.equippedId == deco.id
        if deco.milestoneOnly && !owned {
            if let m = XPMilestones10.all.first(where: { $0.decorationID == deco.id }) {
                Label("Level \(m.level)", systemImage: "lock.fill").font(.system(size: 12, weight: .black)).foregroundStyle(Color.yellow)
            } else {
                Label("Milestone", systemImage: "lock.fill").font(.system(size: 12, weight: .black)).foregroundStyle(Color.yellow)
            }
        } else if worn {
            Button("Worn") { banners.unequip() }.font(.system(size: 12, weight: .bold)).buttonStyle(.borderedProminent).tint(.gray).frame(minHeight: 38)
        } else if owned {
            Button("Wear") { banners.equip(deco.id) }.font(.system(size: 12, weight: .bold)).buttonStyle(.borderedProminent).tint(Color.cortexPurple).frame(minHeight: 38)
        } else {
            Button { _ = banners.buy(deco) } label: {
                HStack(spacing: 5) {
                    Image(systemName: "star.circle.fill").font(.system(size: 11))
                    Text("\(deco.price)").font(.system(size: 13, weight: .black))
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(deco.rarityColor.opacity(0.22), in: Capsule())
                .foregroundStyle(deco.rarityColor)
            }
            .disabled(credits.balance < deco.price)
            .frame(minHeight: 38)
        }
    }
}

// MARK: - XP tiers & milestones (10.0.0)

enum XpTier10 {
    static func name(forLevel level: Int) -> String {
        if level >= 30 { return "Legend" }
        if level >= 20 { return "Supernova" }
        if level >= 15 { return "Nova" }
        if level >= 10 { return "Comet" }
        if level >= 5 { return "Rising Star" }
        return "Spark"
    }
}

struct XPMilestone10: Identifiable {
    let id: String
    let level: Int
    let decorationID: String
    let rewardName: String
}

enum XPMilestones10 {
    static let all: [XPMilestone10] = [
        XPMilestone10(id: "lv3", level: 3, decorationID: "mega9_emberglass_glyphs", rewardName: "Ember Glass Glyphs"),
        XPMilestone10(id: "lv5", level: 5, decorationID: "banner_milestone_dawn", rewardName: "Dawn Chorus Banner"),
        XPMilestone10(id: "lv8", level: 8, decorationID: "mega9_nebuladrift_orbit", rewardName: "Nebula Drift Orbit"),
        XPMilestone10(id: "lv12", level: 12, decorationID: "banner_milestone_aurora", rewardName: "Aurora Crown Banner"),
        XPMilestone10(id: "lv16", level: 16, decorationID: "mega9_eclipsecrown_twinkle", rewardName: "Eclipse Crown Twinkle"),
        XPMilestone10(id: "lv20", level: 20, decorationID: "banner_milestone_galaxy", rewardName: "Galaxy Heart Banner"),
        XPMilestone10(id: "lv25", level: 25, decorationID: "mega9_voidmonarch_glyphs", rewardName: "Void Monarch Glyphs"),
        XPMilestone10(id: "lv30", level: 30, decorationID: "banner_milestone_omega", rewardName: "Omega Dawn Banner"),
    ]
}

/// 10.0.0: a profilfejlec XP-savja — szint, tier-nev es a kovetkezo szintig hianyzo XP.
struct XpProgressBar10: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @ObservedObject var store: CreditStore

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 6) {
                Label("Level \(store.level)", systemImage: "star.fill")
                    .font(.system(size: 12, weight: .black)).foregroundStyle(Color.yellow)
                Text(XpTier10.name(forLevel: store.level))
                    .font(.system(size: 10, weight: .black)).tracking(0.8)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color.cortexPurple.opacity(0.25), in: Capsule())
                    .foregroundStyle(Color.cortexPurple)
                Spacer()
                Text("\(store.xp % 500)/500 XP")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.cortexText.opacity(0.55))
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08)).frame(height: 8)
                    Capsule().fill(LinearGradient(colors: [Color.cortexPurple, .cyan], startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(10, geo.size.width * CGFloat(store.levelProgress)), height: 8)
                        .shadow(color: Color.cortexPurple.opacity(0.55), radius: 4)
                }
            }.frame(height: 8)
            HStack {
                Text("\(store.xpToNext) XP to Level \(store.level + 1)")
                    .font(.caption2).foregroundStyle(Color.cortexText.opacity(0.5))
                Spacer()
                if let next = XPMilestones10.all.first(where: { $0.level > store.level }) {
                    Text("Next reward: Lv\(next.level)").font(.caption2.bold()).foregroundStyle(Color.yellow.opacity(0.85))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 15))
        .overlay(RoundedRectangle(cornerRadius: 15).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }
}
