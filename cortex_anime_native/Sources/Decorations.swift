import SwiftUI

// MARK: - 6.8: avatar decorations, rebuilt
//
// The old set was a list of ids whose artwork came from an external CDN. That had three
// consequences the app actually showed: the images often did not load, nothing moved except a
// thin ring, and the picker's cells swallowed every drag gesture, so the grid could not be
// scrolled. This file replaces the whole thing with art drawn by SwiftUI itself:
//
//  · every decoration is a combination of rings, auras, glyph particles and light rays,
//  · the motion comes from a TimelineView clock, so it animates everywhere (and stops
//    when Reduce Motion or the Motion switch is on),
//  · nothing is downloaded — the same decoration looks identical offline.
//
// Ids of the old catalogue still resolve: an unknown `frame_*` picks the nearest ring, an
// unknown `glow_*` picks the nearest aura, so a saved profile never goes blank.

enum DecorationCategory: String, CaseIterable, Identifiable {
    case frame, aura, weather, cosmic, arcane, seasonal, treasure
    var id: String { rawValue }
    var title: String {
        switch self {
        case .frame: return "Frames"
        case .aura: return "Auras"
        case .weather: return "Weather"
        case .cosmic: return "Cosmic"
        case .arcane: return "Arcane"
        case .seasonal: return "Seasonal"
        case .treasure: return "Treasure"
        }
    }
    var symbol: String {
        switch self {
        case .frame: return "circle.dashed"
        case .aura: return "sun.max.fill"
        case .weather: return "cloud.snow.fill"
        case .cosmic: return "sparkles"
        case .arcane: return "flame.fill"
        case .seasonal: return "gift.fill"
        case .treasure: return "sparkles.rectangle.stack.fill"
        }
    }
}

enum DecorationSlot: String, CaseIterable, Identifiable {
    case frame, aura
    var id: String { rawValue }
    var title: String { self == .frame ? "Frame" : "Aura" }
    var symbol: String { self == .frame ? "circle.dashed" : "sparkles" }
}

enum DecorationStyle: String, Hashable {
    case ring, doubleRing, ticks, hex, starPoints, neonDash
    case auraGlow, auraRays, auraRibbons
    case orbit, twinkle, rise, fall
    case glyphOrbit
    case plasma, halo, crystal, confetti, waves, bolt
    // 1.0.0 — twelve hand drawn styles, each with its own motion
    case runes, constellation, bloom, clockwork, shards, ribbons
    case pixel, spiral, doubleHalo, crownArc, boltRing, snowRing
    // 11.0.0 PRISM premium wave
    case prismRing, planetOrbit, phoenixRing, frostCrown, eclipseVoid, auroraHalo
}

struct CortexDecoration: Identifiable, Hashable {
    let id: String
    let name: String
    let category: DecorationCategory
    let style: DecorationStyle
    let rarity: Int
    let price: Int
    let colors: [Color]
    var glyph: String? = nil

    var rarityName: String { ["Common", "Rare", "Epic", "Legendary"][min(rarity, 3)] }
    var rarityColor: Color {
        switch rarity {
        case 1: return .cyan
        case 2: return Color.cortexPurple
        case 3: return .yellow
        default: return Color(white: 0.62)
        }
    }
    var isFree: Bool { price <= 0 }
    var primary: Color { colors.first ?? Color.cortexPurple }
    var secondary: Color { colors.count > 1 ? colors[1] : primary }

    /// Every decoration the app knows about.
    static let all: [CortexDecoration] = [
        // ---- Frames (a ring around the avatar) ----
        d("frame_cosmic", "Cosmic Ring", .frame, .ring, 0, 0, [Color.cortexPurple, .cyan]),
        d("frame_royal", "Royal Frame", .frame, .ticks, 2, 300, [.yellow, Color(red: 0.85, green: 0.55, blue: 0.1)]),
        d("frame_ocean", "Ocean Frame", .frame, .doubleRing, 0, 0, [.cyan, Color(red: 0.15, green: 0.45, blue: 0.9)]),
        d("frame_sakura", "Sakura Frame", .frame, .doubleRing, 0, 0, [.pink, Color(red: 1, green: 0.78, blue: 0.86)]),
        d("frame_ember", "Ember Frame", .frame, .ring, 2, 450, [.orange, Color(red: 0.85, green: 0.15, blue: 0.1)]),
        d("frame_aurora", "Aurora Frame", .frame, .ring, 2, 450, [.mint, .cyan]),
        d("frame_galaxy", "Galaxy Frame", .frame, .starPoints, 3, 800, [Color.cortexPurple, .pink]),
        d("frame_legend", "Legendary Frame", .frame, .ticks, 3, 1400, [.yellow, .white]),
        d("frame_neon", "Neon Dash", .frame, .neonDash, 2, 500, [Color(red: 0.2, green: 1, blue: 0.75), .cyan]),
        d("frame_noir", "Noir Frame", .frame, .hex, 0, 0, [Color(white: 0.9), Color(white: 0.55)]),

        // ---- Auras (light around, no hard edge) ----
        d("glow_purple", "Purple Aura", .aura, .auraGlow, 0, 0, [Color.cortexPurple, .pink]),
        d("glow_cyan", "Cyan Aura", .aura, .auraGlow, 0, 0, [.cyan, .blue]),
        d("glow_pink", "Rose Aura", .aura, .auraGlow, 0, 0, [.pink, Color(red: 1, green: 0.55, blue: 0.8)]),
        d("glow_green", "Aurora Aura", .aura, .auraRibbons, 0, 0, [.mint, .teal]),
        d("glow_fire", "Fire Aura", .aura, .rise, 1, 350, [.orange, .yellow], glyph: "flame.fill"),
        d("glow_gold", "Golden Aura", .aura, .auraGlow, 2, 600, [.yellow, Color(red: 1, green: 0.85, blue: 0.4)]),
        d("glow_thunder", "Storm Aura", .aura, .twinkle, 2, 600, [Color(red: 0.7, green: 0.8, blue: 1), .white], glyph: "bolt.fill"),
        d("glow_fireflies", "Fireflies", .aura, .orbit, 3, 900, [Color(red: 0.75, green: 1, blue: 0.5), .yellow]),
        d("glow_divine", "Divine Light", .aura, .auraRays, 3, 1500, [.yellow, .white]),
        d("glow_bubble", "Bubbles", .aura, .rise, 0, 0, [.cyan, Color(white: 1)], glyph: "circle.fill"),

        // ---- Weather ----
        d("snow_silver", "Silver Snow", .weather, .fall, 0, 0, [.white, Color(red: 0.75, green: 0.85, blue: 1)], glyph: "snowflake"),
        d("snow_blue", "Winter Snow", .weather, .fall, 1, 250, [Color(red: 0.6, green: 0.8, blue: 1), .white], glyph: "snowflake"),
        d("petals_sakura", "Sakura Petals", .weather, .fall, 2, 400, [.pink, Color(red: 1, green: 0.85, blue: 0.9)], glyph: "leaf.fill"),
        d("petals_autumn", "Autumn Leaves", .weather, .fall, 1, 300, [.orange, Color(red: 0.7, green: 0.35, blue: 0.1)], glyph: "leaf.fill"),
        d("rain_neon", "Neon Rain", .weather, .fall, 2, 450, [Color(red: 0.2, green: 1, blue: 0.85), .cyan], glyph: "drop.fill"),
        d("storm_dark", "Thunderstorm", .weather, .twinkle, 2, 500, [Color(white: 0.85), Color(red: 0.55, green: 0.65, blue: 1)], glyph: "cloud.bolt.fill"),
        d("sun_rays", "Sunlight", .weather, .auraRays, 2, 550, [.yellow, .orange]),
        d("fog_mist", "Mist", .weather, .auraGlow, 1, 250, [Color(white: 0.75), Color(white: 0.5)]),

        // ---- Cosmic ----
        d("orbit_planet", "Planet Orbit", .cosmic, .orbit, 3, 900, [Color(red: 0.6, green: 0.8, blue: 1), .white], glyph: "circle.fill"),
        d("star_field", "Starfield", .cosmic, .twinkle, 2, 600, [.white, Color(red: 0.8, green: 0.85, blue: 1)], glyph: "star.fill"),
        d("moon_halo", "Moon Halo", .cosmic, .auraGlow, 2, 500, [Color(red: 0.9, green: 0.92, blue: 1), Color(white: 0.6)]),
        d("comet_trail", "Comet", .cosmic, .orbit, 3, 850, [.cyan, Color(white: 1)], glyph: "sparkle"),
        d("eclipse", "Eclipse", .cosmic, .ring, 3, 1000, [Color(red: 1, green: 0.75, blue: 0.3), Color(white: 0.2)]),
        d("constellation", "Constellation", .cosmic, .glyphOrbit, 3, 950, [Color(white: 0.95), Color(red: 0.7, green: 0.8, blue: 1)], glyph: "star"),

        // ---- Arcane ----
        d("runes_orbit", "Rune Circle", .arcane, .glyphOrbit, 3, 1200, [Color.cortexPurple, .pink], glyph: "seal"),
        d("bats_night", "Night Bats", .arcane, .glyphOrbit, 2, 700, [Color(red: 0.75, green: 0.6, blue: 1), Color(white: 0.85)], glyph: "moon.stars.fill"),
        d("pumpkin_glow", "Pumpkin Glow", .arcane, .auraGlow, 2, 650, [.orange, Color(red: 0.8, green: 0.3, blue: 0.05)]),
        d("ghost_wisp", "Ghost Wisp", .arcane, .twinkle, 2, 600, [Color(white: 0.95), Color(red: 0.7, green: 0.85, blue: 1)], glyph: "cloud.fill"),
        d("hearts_valentine", "Hearts", .arcane, .rise, 2, 650, [.pink, Color(red: 1, green: 0.45, blue: 0.6)], glyph: "heart.fill"),
        d("crown_gold", "Crown", .arcane, .auraRays, 3, 1100, [.yellow, Color(red: 1, green: 0.9, blue: 0.5)], glyph: "crown.fill"),
        d("skull_dark", "Skull", .arcane, .ring, 2, 700, [Color(white: 0.85), Color(red: 0.5, green: 0.5, blue: 0.6)], glyph: "skull.fill"),
        d("dice_luck", "Lucky Dice", .arcane, .orbit, 2, 750, [.mint, .yellow], glyph: "dice.fill"),

        // ---- Frames, second wave (7.0) ----
        d("frame_plasma", "Plasma Ring", .frame, .plasma, 3, 1600, [Color(red: 0.35, green: 0.95, blue: 1), Color.cortexPurple]),
        d("frame_halo", "Halo", .frame, .halo, 2, 700, [.yellow, .white]),
        d("frame_crystal", "Crystal Edge", .frame, .crystal, 3, 1300, [Color(red: 0.7, green: 0.9, blue: 1), .white]),
        d("frame_wave", "Wave Frame", .frame, .waves, 0, 0, [.cyan, .blue]),
        d("frame_bolt", "Voltage", .frame, .bolt, 3, 1200, [Color(red: 0.85, green: 0.9, blue: 1), .yellow]),
        d("frame_confetti", "Confetti Edge", .frame, .confetti, 2, 800, [.pink, .yellow]),
        d("frame_jade", "Jade Frame", .frame, .ring, 0, 0, [Color(red: 0.25, green: 0.85, blue: 0.55), Color(red: 0.1, green: 0.5, blue: 0.35)]),
        d("frame_ruby", "Ruby Frame", .frame, .ring, 2, 550, [Color(red: 0.95, green: 0.25, blue: 0.35), Color(red: 0.6, green: 0.05, blue: 0.15)]),
        d("frame_sapphire", "Sapphire Frame", .frame, .doubleRing, 2, 550, [Color(red: 0.25, green: 0.5, blue: 1), .cyan]),
        d("frame_amethyst", "Amethyst Frame", .frame, .doubleRing, 2, 550, [Color.cortexPurple, Color(red: 0.55, green: 0.3, blue: 0.9)]),
        d("frame_rose_gold", "Rose Gold", .frame, .ticks, 2, 600, [Color(red: 1, green: 0.75, blue: 0.7), Color(red: 0.9, green: 0.55, blue: 0.5)]),
        d("frame_obsidian", "Obsidian", .frame, .hex, 3, 1150, [Color(white: 0.35), Color(red: 0.55, green: 0.3, blue: 0.9)]),

        // ---- Auras, second wave ----
        d("glow_plasma", "Plasma Aura", .aura, .plasma, 3, 1500, [Color(red: 0.4, green: 0.95, blue: 1), .pink]),
        d("glow_halo", "Halo Aura", .aura, .halo, 3, 1400, [.yellow, .white]),
        d("glow_crystal", "Crystal Aura", .aura, .crystal, 2, 700, [Color(red: 0.65, green: 0.85, blue: 1), .white]),
        d("glow_ember", "Ember Sparks", .aura, .rise, 2, 600, [.orange, Color(red: 1, green: 0.85, blue: 0.4)], glyph: "flame.fill"),
        d("glow_mint", "Mint Aura", .aura, .auraGlow, 0, 0, [.mint, Color(red: 0.5, green: 1, blue: 0.85)]),
        d("glow_rose", "Rose Aura", .aura, .auraRibbons, 2, 450, [Color(red: 1, green: 0.4, blue: 0.55), .pink]),
        d("glow_lavender", "Lavender Aura", .aura, .auraGlow, 0, 0, [Color(red: 0.75, green: 0.7, blue: 1), .white]),
        d("glow_iridescent", "Iridescent", .aura, .crystal, 3, 1250, [.pink, .cyan]),
        d("glow_holy", "Holy Light", .aura, .auraRays, 3, 1700, [.yellow, Color(red: 1, green: 0.95, blue: 0.8)]),
        d("glow_void", "Void Aura", .aura, .plasma, 3, 1350, [Color(red: 0.4, green: 0.2, blue: 0.7), Color(white: 0.15)]),


        // ---- Free wave (7.1): a full starting kit, so a new account can look good on day one ----
        d("frame_simple", "Simple Ring", .frame, .ring, 0, 0, [Color(white: 0.92), Color(white: 0.62)]),
        d("frame_dashed", "Dashed Ring", .frame, .neonDash, 0, 0, [Color(white: 0.88), Color.cortexPurple]),
        d("frame_soft", "Soft Edge", .frame, .doubleRing, 0, 0, [Color(red: 0.7, green: 0.75, blue: 1), .white]),
        d("frame_starlight", "Starlight", .frame, .starPoints, 0, 0, [.white, .cyan]),
        d("glow_soft", "Soft Glow", .aura, .auraGlow, 0, 0, [Color(red: 1, green: 0.72, blue: 0.6), Color(red: 1, green: 0.9, blue: 0.86)]),
        d("glow_sunrise", "Sunrise", .aura, .auraRays, 0, 0, [.orange, .yellow]),
        d("glow_ocean", "Ocean Mist", .aura, .auraRibbons, 0, 0, [.teal, .cyan]),
        d("glow_candy", "Candy", .aura, .twinkle, 0, 0, [.pink, .mint]),
        d("glow_neon", "Neon Pulse", .aura, .plasma, 0, 0, [Color(red: 0.3, green: 1, blue: 0.7), .cyan]),
        d("glow_frost", "Frost Halo", .aura, .halo, 0, 0, [Color(red: 0.8, green: 0.92, blue: 1), .white]),
        d("glow_peach", "Peach", .aura, .auraGlow, 0, 0, [Color(red: 1, green: 0.6, blue: 0.45), .white]),
        d("glow_lime", "Lime Sparks", .aura, .orbit, 0, 0, [Color(red: 0.6, green: 1, blue: 0.2), .yellow]),
        d("glow_sky", "Sky", .aura, .auraGlow, 0, 0, [Color(red: 0.45, green: 0.8, blue: 1), .white]),
        d("glow_grape", "Grape", .aura, .auraGlow, 0, 0, [Color(red: 0.6, green: 0.35, blue: 1), .pink]),
        d("glow_rosegold", "Rose Gold Aura", .aura, .auraRibbons, 0, 0, [Color(red: 1, green: 0.7, blue: 0.65), Color(red: 0.95, green: 0.6, blue: 0.5)]),
        d("glow_spectrum", "Spectrum", .aura, .crystal, 0, 0, [.cyan, .pink]),
        d("petals_free", "Petal Drift", .weather, .fall, 0, 0, [Color(red: 1, green: 0.8, blue: 0.86), .pink], glyph: "leaf.fill"),
        d("stars_free", "Stardust", .cosmic, .twinkle, 0, 0, [.white, Color(red: 0.85, green: 0.9, blue: 1)], glyph: "star.fill"),

        // ---- Free wave, end ----
        // ---- Weather / effects ----
        d("petals_cherry", "Cherry Blossom", .weather, .fall, 2, 480, [Color(red: 1, green: 0.78, blue: 0.85), .pink], glyph: "leaf.fill"),
        d("snow_gold", "Golden Snow", .weather, .fall, 3, 950, [.yellow, Color(red: 1, green: 0.9, blue: 0.6)], glyph: "snowflake"),
        d("bubbles_blue", "Bubbles", .weather, .rise, 1, 260, [Color(red: 0.6, green: 0.85, blue: 1), .white], glyph: "circle.fill"),
        d("confetti_party", "Confetti", .weather, .confetti, 2, 620, [.pink, .yellow]),
        d("waves_ocean", "Ocean Waves", .weather, .waves, 2, 560, [.cyan, Color(red: 0.1, green: 0.4, blue: 0.7)]),
        d("aurora_borealis", "Aurora Borealis", .weather, .waves, 3, 1100, [.mint, Color(red: 0.4, green: 0.6, blue: 1)]),
        d("leaves_maple", "Maple Leaves", .weather, .fall, 1, 300, [Color(red: 0.8, green: 0.3, blue: 0.1), .orange], glyph: "leaf.fill"),
        d("sparks_weld", "Sparks", .weather, .rise, 2, 520, [.yellow, .orange], glyph: "sparkle"),
        d("fog_night", "Night Fog", .weather, .auraGlow, 2, 480, [Color(red: 0.55, green: 0.6, blue: 0.75), Color(white: 0.3)]),

        // ---- Cosmic, second wave ----
        d("saturn_rings", "Saturn", .cosmic, .halo, 3, 1200, [Color(red: 1, green: 0.85, blue: 0.6), Color(red: 0.8, green: 0.6, blue: 0.3)]),
        d("nebula_veil", "Nebula Veil", .cosmic, .waves, 3, 1180, [Color.cortexPurple, .pink]),
        d("meteor_shower", "Meteor Shower", .cosmic, .fall, 3, 1250, [Color(red: 1, green: 0.9, blue: 0.7), .cyan], glyph: "sparkle"),
        d("black_hole", "Black Hole", .cosmic, .plasma, 3, 1500, [Color(red: 0.3, green: 0.1, blue: 0.5), Color(white: 0.9)]),
        d("solar_flare", "Solar Flare", .cosmic, .auraRays, 3, 1300, [.orange, .yellow]),
        d("stardust", "Stardust", .cosmic, .twinkle, 2, 580, [Color(red: 0.9, green: 0.85, blue: 1), .white], glyph: "sparkle"),
        d("moon_crescent", "Crescent", .cosmic, .halo, 2, 640, [Color(red: 0.85, green: 0.9, blue: 1), Color(white: 0.7)]),
        d("galaxy_spiral", "Galaxy Spiral", .cosmic, .crystal, 3, 1400, [.pink, Color.cortexPurple]),

        // ---- Arcane, second wave ----
        d("pentagram", "Arcane Circle", .arcane, .glyphOrbit, 3, 1300, [Color(red: 1, green: 0.35, blue: 0.45), Color(red: 0.6, green: 0.1, blue: 0.3)], glyph: "seal"),
        d("lightning_magic", "Storm Sigil", .arcane, .bolt, 2, 700, [Color(red: 0.7, green: 0.85, blue: 1), .white]),
        d("crystal_ball", "Crystal Ball", .arcane, .crystal, 3, 1200, [Color(red: 0.7, green: 0.8, blue: 1), .white]),
        d("elixir_potion", "Elixir", .arcane, .rise, 2, 600, [.mint, Color(red: 0.4, green: 0.9, blue: 0.6)], glyph: "drop.fill"),
        d("feather_angel", "Angel Feather", .arcane, .fall, 2, 660, [Color(white: 0.98), Color(red: 0.85, green: 0.85, blue: 0.95)], glyph: "leaf.fill"),
        d("sword_glow", "Blade", .arcane, .bolt, 2, 720, [Color(red: 0.85, green: 0.9, blue: 1)], glyph: "bolt.fill"),
        d("clover_luck", "Four-leaf Clover", .arcane, .twinkle, 1, 320, [Color(red: 0.3, green: 0.85, blue: 0.5), .mint], glyph: "leaf.fill"),
        d("mask_spirit", "Spirit Mask", .arcane, .glyphOrbit, 2, 690, [Color(red: 1, green: 0.6, blue: 0.4), Color(red: 0.8, green: 0.3, blue: 0.2)], glyph: "theatermasks.fill"),

        // ---- Seasonal (7.0) ----
        d("season_winter", "Winter Wreath", .seasonal, .halo, 2, 700, [Color(red: 0.3, green: 0.8, blue: 0.5), Color(red: 0.9, green: 0.2, blue: 0.25)], glyph: "snowflake"),
        d("season_spring", "Spring Bloom", .seasonal, .confetti, 2, 700, [.pink, .mint], glyph: "leaf.fill"),
        d("season_summer", "Summer Sun", .seasonal, .auraRays, 2, 700, [.yellow, .orange]),
        d("season_autumn", "Autumn Harvest", .seasonal, .fall, 2, 700, [.orange, Color(red: 0.6, green: 0.3, blue: 0.1)], glyph: "leaf.fill"),
        d("season_newyear", "New Year", .seasonal, .confetti, 3, 1200, [.yellow, .white], glyph: "sparkles"),
        d("season_valentine", "Valentine", .seasonal, .rise, 2, 680, [Color(red: 1, green: 0.35, blue: 0.5), .pink], glyph: "heart.fill"),
        d("season_halloween", "Halloween", .seasonal, .glyphOrbit, 2, 750, [.orange, Color(red: 0.5, green: 0.2, blue: 0.7)], glyph: "moon.stars.fill"),
        d("season_birthday", "Birthday", .seasonal, .confetti, 2, 650, [.cyan, .pink], glyph: "birthday.cake.fill"),

        // ---- Treasure (rare drops) ----
        d("treasure_coin", "Gold Coin", .treasure, .orbit, 2, 800, [.yellow, Color(red: 0.85, green: 0.6, blue: 0.1)], glyph: "circle.fill"),
        d("treasure_gem", "Gem Shard", .treasure, .crystal, 3, 1350, [.cyan, .pink]),
        d("treasure_crown", "Royal Crown", .treasure, .halo, 3, 1600, [.yellow, .white], glyph: "crown.fill"),
        d("treasure_scroll", "Ancient Scroll", .treasure, .waves, 2, 780, [Color(red: 0.9, green: 0.8, blue: 0.6), Color(red: 0.6, green: 0.45, blue: 0.25)]),
        d("treasure_key", "Golden Key", .treasure, .twinkle, 2, 820, [.yellow, Color(red: 1, green: 0.9, blue: 0.6)], glyph: "key.fill"),
        d("treasure_chest", "Treasure Chest", .treasure, .confetti, 3, 1450, [Color(red: 0.6, green: 0.35, blue: 0.15), .yellow], glyph: "shippingbox.fill"),
        d("treasure_amethyst", "Amethyst Cluster", .treasure, .crystal, 3, 1250, [Color(red: 0.65, green: 0.4, blue: 0.95), .white]),
        d("treasure_star", "Lucky Star", .treasure, .twinkle, 3, 1150, [.yellow, .white], glyph: "star.fill"),

        // ---- 7.3 wave: eleven new pieces, four of them free ----
        d("frame_sunfire", "Sunfire Ring", .frame, .ring, 0, 0, [.orange, .yellow]),
        d("frame_lagoon", "Lagoon Frame", .frame, .waves, 0, 0, [.teal, .cyan]),
        d("glow_lavender_mist", "Lavender Mist", .aura, .auraGlow, 0, 0, [Color(red: 0.72, green: 0.62, blue: 1), .pink]),
        d("glow_ice", "Ice Aura", .aura, .auraGlow, 0, 0, [Color(red: 0.75, green: 0.92, blue: 1), .cyan]),
        d("frame_holo", "Holo Edge", .frame, .neonDash, 2, 900, [Color(red: 0.35, green: 0.95, blue: 1), Color(red: 1, green: 0.35, blue: 0.85)]),
        d("frame_ashen", "Ashen Frame", .frame, .crystal, 2, 750, [Color(white: 0.7), Color(red: 0.55, green: 0.35, blue: 0.25)]),
        d("glow_prism", "Prism Aura", .aura, .auraRibbons, 2, 800, [.cyan, .pink]),
        d("glow_verdant", "Verdant Aura", .aura, .auraRibbons, 1, 480, [Color(red: 0.35, green: 0.9, blue: 0.45), Color(red: 0.1, green: 0.5, blue: 0.3)]),
        d("petals_cherry_fall", "Cherry Fall", .weather, .fall, 1, 380, [Color(red: 1, green: 0.55, blue: 0.7), Color(red: 1, green: 0.85, blue: 0.9)], glyph: "leaf.fill"),
        d("rain_monsoon", "Monsoon", .weather, .fall, 1, 420, [Color(red: 0.5, green: 0.7, blue: 1), .white], glyph: "drop.fill"),
        d("star_shooting", "Shooting Star", .cosmic, .orbit, 3, 1050, [.white, .cyan], glyph: "sparkle"),
        d("nebula_veil_soft", "Nebula Veil Soft", .cosmic, .auraGlow, 2, 720, [Color(red: 0.55, green: 0.3, blue: 0.95), Color(red: 0.2, green: 0.35, blue: 0.9)]),
        d("glyph_kanji", "Ink Seal", .arcane, .glyphOrbit, 3, 1250, [Color(red: 1, green: 0.35, blue: 0.35), .white], glyph: "seal.fill"),
        d("crown_obsidian", "Obsidian Crown", .arcane, .halo, 3, 1500, [Color(white: 0.5), Color(red: 0.6, green: 0.3, blue: 0.95)], glyph: "crown.fill"),

        // ---- 1.0.0 wave: forty six pieces drawn for this release ----
        // Frames
        d("frame_runic", "Runic Ward", .frame, .runes, 3, 1500, [Color(red: 0.55, green: 0.85, blue: 1), Color(red: 0.75, green: 0.55, blue: 1)]),
        d("frame_starchart", "Star Chart", .frame, .constellation, 3, 1450, [Color(white: 0.95), Color(red: 0.6, green: 0.75, blue: 1)]),
        d("frame_clockwork", "Clockwork", .frame, .clockwork, 2, 850, [Color(red: 0.85, green: 0.7, blue: 0.45), Color(red: 0.45, green: 0.3, blue: 0.15)]),
        d("frame_shards", "Crystal Shards", .frame, .shards, 3, 1300, [Color(red: 0.7, green: 0.92, blue: 1), .white]),
        d("frame_ribbon", "Silk Ribbon", .frame, .ribbons, 1, 450, [Color(red: 1, green: 0.62, blue: 0.72), Color(red: 1, green: 0.85, blue: 0.9)]),
        d("frame_pixel", "Pixel Edge", .frame, .pixel, 1, 400, [Color(red: 0.45, green: 1, blue: 0.6), Color(red: 0.2, green: 0.7, blue: 0.45)]),
        d("frame_crown_arc", "Crown Arc", .frame, .crownArc, 3, 1650, [.yellow, Color(red: 1, green: 0.92, blue: 0.55)]),
        d("frame_storm_ring", "Storm Ring", .frame, .boltRing, 2, 900, [Color(red: 0.72, green: 0.82, blue: 1), .white]),
        d("frame_snow_crystal", "Snow Crystal", .frame, .snowRing, 2, 800, [Color(red: 0.82, green: 0.94, blue: 1), .white]),
        d("frame_twin_halo", "Twin Halo", .frame, .doubleHalo, 2, 950, [Color(red: 1, green: 0.88, blue: 0.6), Color(red: 1, green: 0.7, blue: 0.3)]),
        d("frame_bloom", "Petal Frame", .frame, .bloom, 0, 0, [Color(red: 1, green: 0.72, blue: 0.82), Color(red: 0.95, green: 0.5, blue: 0.68)]),
        d("frame_spiral", "Spiral Edge", .frame, .spiral, 0, 0, [Color(red: 0.6, green: 0.9, blue: 1), Color(red: 0.35, green: 0.6, blue: 1)]),

        // Auras
        d("glow_runic", "Ward Aura", .aura, .runes, 2, 700, [Color(red: 0.5, green: 0.85, blue: 1), Color(red: 0.7, green: 0.5, blue: 1)]),
        d("glow_bloom", "Bloom Aura", .aura, .bloom, 2, 750, [Color(red: 1, green: 0.6, blue: 0.75), Color(red: 1, green: 0.85, blue: 0.9)]),
        d("glow_ribbon", "Ribbon Weave", .aura, .ribbons, 2, 700, [Color(red: 1, green: 0.7, blue: 0.55), Color(red: 1, green: 0.9, blue: 0.75)]),
        d("glow_spiral", "Spiral Drift", .aura, .spiral, 3, 1200, [Color(red: 0.55, green: 0.8, blue: 1), Color.cortexPurple]),
        d("glow_snow", "Snow Aura", .aura, .snowRing, 1, 380, [Color(red: 0.85, green: 0.95, blue: 1), .white]),
        d("glow_pixel_dust", "Pixel Dust", .aura, .pixel, 1, 320, [Color(red: 0.5, green: 1, blue: 0.7), .cyan]),
        d("glow_starchart", "Star Chart Aura", .aura, .constellation, 3, 1150, [Color(white: 0.95), Color(red: 0.65, green: 0.8, blue: 1)]),
        d("glow_shard_halo", "Shard Halo", .aura, .shards, 2, 720, [Color(red: 0.75, green: 0.9, blue: 1), Color(red: 0.95, green: 0.8, blue: 1)]),
        d("glow_clock", "Time Aura", .aura, .clockwork, 2, 680, [Color(red: 0.9, green: 0.78, blue: 0.5), Color(red: 0.55, green: 0.4, blue: 0.2)]),
        d("glow_crown_light", "Crown Light", .aura, .crownArc, 3, 1400, [.yellow, .white]),
        d("glow_bolts", "Voltage Aura", .aura, .boltRing, 2, 640, [Color(red: 0.75, green: 0.85, blue: 1), .yellow]),
        d("glow_halo_twin", "Twin Halo Aura", .aura, .doubleHalo, 1, 420, [Color(red: 1, green: 0.85, blue: 0.7), .white]),

        // Weather
        d("weather_bloom", "Petal Bloom", .weather, .bloom, 1, 420, [Color(red: 1, green: 0.7, blue: 0.8), .pink]),
        d("weather_snowcrystal", "Crystal Snow", .weather, .snowRing, 2, 560, [Color(red: 0.85, green: 0.95, blue: 1), .white]),
        d("weather_bolts", "Chain Lightning", .weather, .boltRing, 3, 980, [Color(red: 0.8, green: 0.88, blue: 1), .yellow]),
        d("weather_pixels", "8-bit Rain", .weather, .pixel, 1, 300, [Color(red: 0.45, green: 0.95, blue: 0.75), .cyan]),
        d("weather_ribbons", "Aurora Ribbons", .weather, .ribbons, 3, 1050, [.mint, Color(red: 0.6, green: 0.55, blue: 1)]),
        d("weather_shards", "Ice Shards", .weather, .shards, 2, 620, [Color(red: 0.8, green: 0.95, blue: 1), .cyan]),
        d("weather_spiral", "Wind Spiral", .weather, .spiral, 2, 580, [Color(red: 0.9, green: 0.95, blue: 1), Color(red: 0.6, green: 0.8, blue: 1)]),

        // Cosmic
        d("cosmic_starchart", "Constellation Cage", .cosmic, .constellation, 3, 1250, [Color(white: 0.98), Color(red: 0.6, green: 0.7, blue: 1)]),
        d("cosmic_spiral", "Spiral Galaxy", .cosmic, .spiral, 3, 1350, [Color(red: 1, green: 0.7, blue: 0.9), Color.cortexPurple]),
        d("cosmic_twin_halo", "Binary Halo", .cosmic, .doubleHalo, 2, 800, [Color(red: 0.9, green: 0.85, blue: 1), .cyan]),
        d("cosmic_star_ring", "Star Ring", .cosmic, .constellation, 2, 720, [.white, .cyan]),
        d("cosmic_comet_chain", "Comet Chain", .cosmic, .spiral, 3, 1100, [Color(red: 1, green: 0.92, blue: 0.7), .cyan]),

        // Arcane
        d("arcane_runes", "Rune Ward", .arcane, .runes, 3, 1300, [Color(red: 1, green: 0.45, blue: 0.55), Color(red: 0.7, green: 0.2, blue: 0.5)]),
        d("arcane_crown", "Crown Sigil", .arcane, .crownArc, 3, 1500, [Color(red: 1, green: 0.85, blue: 0.45), Color(red: 0.8, green: 0.4, blue: 0.6)]),
        d("arcane_clock", "Fate Clock", .arcane, .clockwork, 3, 1150, [Color(red: 0.85, green: 0.8, blue: 1), Color(red: 0.45, green: 0.35, blue: 0.7)]),
        d("arcane_shards", "Arcane Shards", .arcane, .shards, 3, 1200, [Color(red: 0.85, green: 0.6, blue: 1), .pink]),
        d("arcane_bloom", "Soul Bloom", .arcane, .bloom, 3, 1250, [Color(red: 0.6, green: 0.95, blue: 0.85), Color(red: 0.4, green: 0.5, blue: 1)]),
        d("arcane_pixel", "Glyph Pixels", .arcane, .pixel, 1, 350, [Color(red: 1, green: 0.55, blue: 0.45), .yellow]),

        // Seasonal
        d("season_bloom_ring", "Spring Bloom Ring", .seasonal, .bloom, 2, 700, [Color(red: 1, green: 0.75, blue: 0.85), .mint]),
        d("season_winter_halo", "Winter Halo", .seasonal, .snowRing, 2, 700, [Color(red: 0.85, green: 0.95, blue: 1), Color(red: 0.55, green: 0.75, blue: 1)]),
        d("season_fireworks", "Fireworks", .seasonal, .spiral, 3, 1200, [Color(red: 1, green: 0.75, blue: 0.3), .pink]),
        d("season_storm", "Summer Storm", .seasonal, .boltRing, 2, 750, [Color(red: 0.75, green: 0.9, blue: 1), .white]),
        d("season_ribbon", "Festival Ribbon", .seasonal, .ribbons, 2, 700, [Color(red: 1, green: 0.55, blue: 0.5), .yellow]),

        // Treasure
        d("treasure_gears", "Golden Gears", .treasure, .clockwork, 3, 1400, [.yellow, Color(red: 0.8, green: 0.6, blue: 0.2)]),
        d("treasure_gem_ring", "Gem Ring", .treasure, .shards, 3, 1300, [Color(red: 0.5, green: 0.95, blue: 0.9), Color(red: 0.9, green: 0.5, blue: 0.95)]),
        d("treasure_pixel_coin", "Pixel Coin", .treasure, .pixel, 2, 600, [.yellow, Color(red: 0.85, green: 0.65, blue: 0.1)]),
        d("treasure_crown_arc", "Golden Crown Arc", .treasure, .crownArc, 3, 1600, [.yellow, .white]),
        d("treasure_spiral", "Golden Spiral", .treasure, .spiral, 3, 1500, [.yellow, Color(red: 1, green: 0.9, blue: 0.6)]),
        d("treasure_constellation", "Treasure Map", .treasure, .constellation, 2, 780, [Color(red: 1, green: 0.9, blue: 0.65), Color(red: 0.7, green: 0.5, blue: 0.2)]),
        // ---- 5.0.0 HOLIDAY PACK (52 új) ----
        // Tél / karácsony
        d("frame_snowfall", "Snowfall Frame", .seasonal, .snowRing, 2, 420, [.cyan, .white], glyph: "snowflake"),
        d("frame_frost", "Frost Frame", .seasonal, .hex, 1, 240, [Color(red: 0.6, green: 0.85, blue: 1), .white]),
        d("frame_claus", "Santa Frame", .seasonal, .crownArc, 3, 900, [.red, .white], glyph: "gift.fill"),
        d("frame_jingle", "Jingle Bells", .seasonal, .ticks, 1, 260, [.yellow, .red], glyph: "bell.fill"),
        d("frame_nutcracker", "Nutcracker", .seasonal, .starPoints, 2, 480, [.red, .yellow]),
        d("frame_glacier", "Glacier Ring", .frame, .doubleRing, 1, 220, [.cyan, .mint]),
        d("frame_candycane", "Candy Cane", .seasonal, .neonDash, 1, 250, [.red, .white]),
        d("aura_snowglobe", "Snowglobe", .seasonal, .glyphOrbit, 2, 460, [.white, .cyan], glyph: "snowflake"),
        d("aura_frostfall", "Frostfall", .aura, .fall, 1, 200, [.cyan, .white]),
        d("aura_northstar", "North Star", .seasonal, .halo, 2, 520, [.yellow, .white], glyph: "star.fill"),
        d("aura_firlight", "Fir Lights", .seasonal, .twinkle, 1, 280, [.green, .yellow]),
        d("aura_iceshard", "Ice Shards", .aura, .crystal, 2, 420, [Color(red: 0.65, green: 0.88, blue: 1), .white]),
        d("aura_cocoa", "Cocoa Steam", .seasonal, .rise, 0, 120, [.brown, .white]),
        d("aura_auroraborealis", "Aurora Borealis", .seasonal, .auraRibbons, 3, 880, [.cyan, .mint, .purple]),
        d("aura_wintermoon", "Winter Moon", .aura, .halo, 2, 380, [Color(white: 0.92), .cyan]),
        d("aura_bells", "Silver Bells", .seasonal, .glyphOrbit, 1, 240, [Color(white: 0.85), .white], glyph: "bell.fill"),
        d("aura_gingerbread", "Gingerbread", .seasonal, .waves, 1, 200, [.brown, .red]),
        d("season_yulelog", "Yule Glow", .seasonal, .plasma, 2, 340, [.orange, .red]),
        d("season_firstsnow", "First Snow", .seasonal, .fall, 1, 180, [.white, .cyan]),
        d("treasure_snowglobe", "Snow Globe", .treasure, .glyphOrbit, 3, 760, [.cyan, .white], glyph: "snowflake"),
        // Szilveszter / ünnepek
        d("frame_fireworks", "Fireworks Frame", .seasonal, .confetti, 3, 820, [.yellow, .pink, .cyan]),
        d("frame_goldparty", "Gold Party", .seasonal, .doubleRing, 2, 400, [.yellow, .white]),
        d("aura_confetti", "Confetti Rain", .aura, .confetti, 2, 440, [.yellow, .pink, .cyan]),
        d("aura_champagne", "Champagne", .seasonal, .rise, 2, 360, [.yellow, .white], glyph: "sparkle"),
        d("season_midnight", "Midnight Clock", .seasonal, .clockwork, 3, 700, [.purple, .yellow]),
        d("season_newyearglow", "New Year Glow", .seasonal, .auraGlow, 1, 260, [.yellow, .orange]),
        // Valentin
        d("frame_rose", "Rose Frame", .seasonal, .bloom, 2, 380, [.pink, .red]),
        d("frame_cupid", "Cupid Frame", .seasonal, .starPoints, 2, 420, [.pink, .white], glyph: "heart.fill"),
        d("aura_lovelift", "Love Lift", .aura, .rise, 1, 220, [.pink, .white], glyph: "heart.fill"),
        d("aura_sweetheart", "Sweetheart", .seasonal, .auraGlow, 1, 240, [.pink, .red]),
        d("aura_heartstrings", "Heart Strings", .seasonal, .auraRibbons, 2, 380, [.pink, .red], glyph: "heart.fill"),
        d("season_valentinehalo", "Valentine Halo", .seasonal, .halo, 2, 340, [.pink, .white]),
        // Halloween
        d("frame_pumpkin", "Pumpkin Frame", .seasonal, .ticks, 2, 360, [.orange, .green], glyph: "flame.fill"),
        d("frame_batwing", "Bat Wings", .seasonal, .shards, 2, 460, [.purple, .orange]),
        d("aura_bats", "Bat Swarm", .aura, .orbit, 2, 420, [.purple, .black], glyph: "bat.fill"),
        d("aura_spell", "Spellbound", .seasonal, .runes, 3, 640, [.purple, .green], glyph: "flame.fill"),
        d("aura_spooky", "Spooky Glow", .aura, .auraGlow, 1, 200, [.green, .purple]),
        d("season_ghostly", "Ghostly Veil", .seasonal, .waves, 2, 340, [.white, .purple], glyph: "ghost"),
        d("season_candyhaul", "Candy Haul", .seasonal, .confetti, 1, 260, [.orange, .yellow, .pink]),
        // Ősz
        d("frame_harvest", "Harvest Frame", .seasonal, .ring, 1, 180, [.orange, .brown]),
        d("aura_leafdrift", "Leaf Drift", .aura, .fall, 1, 210, [.orange, .yellow, .brown], glyph: "leaf.fill"),
        d("aura_maple", "Maple Aura", .aura, .auraGlow, 1, 190, [.red, .orange]),
        d("season_amber", "Amber Waves", .seasonal, .waves, 1, 240, [.orange, .brown]),
        // Tavasz
        d("frame_sakurafall", "Sakura Fall", .seasonal, .doubleRing, 2, 380, [.pink, Color(red: 1, green: 0.85, blue: 0.9)]),
        d("aura_petaldrift", "Petal Drift", .aura, .fall, 1, 220, [.pink, .white]),
        d("aura_blossom", "Blossom", .seasonal, .bloom, 2, 360, [.pink, .mint]),
        d("season_springdawn", "Spring Dawn", .seasonal, .auraRays, 2, 320, [.pink, .yellow]),
        // Nyár
        d("frame_solar", "Solar Frame", .seasonal, .auraRays, 2, 360, [.yellow, .orange], glyph: "sun.max.fill"),
        d("frame_wavecrest", "Wave Crest", .seasonal, .waves, 1, 200, [.cyan, .blue]),
        d("aura_sunburst", "Sunburst", .aura, .auraRays, 1, 220, [.yellow, .mint]),
        d("season_sparkleparty", "Sparkle Party", .seasonal, .twinkle, 2, 340, [.yellow, .cyan, .pink], glyph: "sparkle"),
        // ---- 9.0.0 MEGA wave: 312 new decorations (26 palettes x 12 styles) ----
        d("mega9_emberglass_ring", "Ember Glass Ring", .frame, .ring, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega9_emberglass_twinring", "Ember Glass Twin Ring", .frame, .doubleRing, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega9_emberglass_ticks", "Ember Glass Tick Crown", .frame, .ticks, 0, 80, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega9_emberglass_glow", "Ember Glass Glow", .aura, .auraGlow, 0, 120, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega9_emberglass_rays", "Ember Glass Rays", .aura, .auraRays, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega9_emberglass_halo", "Ember Glass Halo", .cosmic, .halo, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "sparkle"),
        d("mega9_emberglass_orbit", "Ember Glass Orbit", .cosmic, .orbit, 0, 80, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "circle.fill"),
        d("mega9_emberglass_twinkle", "Ember Glass Twinkle", .cosmic, .twinkle, 0, 120, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "star.fill"),
        d("mega9_emberglass_drift", "Ember Glass Drift", .weather, .fall, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "snowflake"),
        d("mega9_emberglass_glyphs", "Ember Glass Glyphs", .arcane, .glyphOrbit, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "sparkles"),
        d("mega9_emberglass_crystal", "Ember Glass Crystal", .treasure, .crystal, 0, 80, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "diamond.fill"),
        d("mega9_emberglass_ribbons", "Ember Glass Ribbons", .seasonal, .auraRibbons, 0, 120, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega9_oceanmist_ring", "Ocean Mist Ring", .frame, .ring, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega9_oceanmist_twinring", "Ocean Mist Twin Ring", .frame, .doubleRing, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega9_oceanmist_ticks", "Ocean Mist Tick Crown", .frame, .ticks, 0, 80, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega9_oceanmist_glow", "Ocean Mist Glow", .aura, .auraGlow, 0, 120, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega9_oceanmist_rays", "Ocean Mist Rays", .aura, .auraRays, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega9_oceanmist_halo", "Ocean Mist Halo", .cosmic, .halo, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "sparkle"),
        d("mega9_oceanmist_orbit", "Ocean Mist Orbit", .cosmic, .orbit, 0, 80, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "circle.fill"),
        d("mega9_oceanmist_twinkle", "Ocean Mist Twinkle", .cosmic, .twinkle, 0, 120, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "star.fill"),
        d("mega9_oceanmist_drift", "Ocean Mist Drift", .weather, .fall, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "snowflake"),
        d("mega9_oceanmist_glyphs", "Ocean Mist Glyphs", .arcane, .glyphOrbit, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "sparkles"),
        d("mega9_oceanmist_crystal", "Ocean Mist Crystal", .treasure, .crystal, 0, 80, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "diamond.fill"),
        d("mega9_oceanmist_ribbons", "Ocean Mist Ribbons", .seasonal, .auraRibbons, 0, 120, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega9_sakurasilk_ring", "Sakura Silk Ring", .frame, .ring, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega9_sakurasilk_twinring", "Sakura Silk Twin Ring", .frame, .doubleRing, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega9_sakurasilk_ticks", "Sakura Silk Tick Crown", .frame, .ticks, 0, 80, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega9_sakurasilk_glow", "Sakura Silk Glow", .aura, .auraGlow, 0, 120, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega9_sakurasilk_rays", "Sakura Silk Rays", .aura, .auraRays, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega9_sakurasilk_halo", "Sakura Silk Halo", .cosmic, .halo, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "sparkle"),
        d("mega9_sakurasilk_orbit", "Sakura Silk Orbit", .cosmic, .orbit, 0, 80, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "circle.fill"),
        d("mega9_sakurasilk_twinkle", "Sakura Silk Twinkle", .cosmic, .twinkle, 0, 120, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "star.fill"),
        d("mega9_sakurasilk_drift", "Sakura Silk Drift", .weather, .fall, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "snowflake"),
        d("mega9_sakurasilk_glyphs", "Sakura Silk Glyphs", .arcane, .glyphOrbit, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "sparkles"),
        d("mega9_sakurasilk_crystal", "Sakura Silk Crystal", .treasure, .crystal, 0, 80, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "diamond.fill"),
        d("mega9_sakurasilk_ribbons", "Sakura Silk Ribbons", .seasonal, .auraRibbons, 0, 120, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega9_mintmeadow_ring", "Mint Meadow Ring", .frame, .ring, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega9_mintmeadow_twinring", "Mint Meadow Twin Ring", .frame, .doubleRing, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega9_mintmeadow_ticks", "Mint Meadow Tick Crown", .frame, .ticks, 0, 80, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega9_mintmeadow_glow", "Mint Meadow Glow", .aura, .auraGlow, 0, 120, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega9_mintmeadow_rays", "Mint Meadow Rays", .aura, .auraRays, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega9_mintmeadow_halo", "Mint Meadow Halo", .cosmic, .halo, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "sparkle"),
        d("mega9_mintmeadow_orbit", "Mint Meadow Orbit", .cosmic, .orbit, 0, 80, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "circle.fill"),
        d("mega9_mintmeadow_twinkle", "Mint Meadow Twinkle", .cosmic, .twinkle, 0, 120, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "star.fill"),
        d("mega9_mintmeadow_drift", "Mint Meadow Drift", .weather, .fall, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "snowflake"),
        d("mega9_mintmeadow_glyphs", "Mint Meadow Glyphs", .arcane, .glyphOrbit, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "sparkles"),
        d("mega9_mintmeadow_crystal", "Mint Meadow Crystal", .treasure, .crystal, 0, 80, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "diamond.fill"),
        d("mega9_mintmeadow_ribbons", "Mint Meadow Ribbons", .seasonal, .auraRibbons, 0, 120, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega9_sanddune_ring", "Sand Dune Ring", .frame, .ring, 0, 0, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)]),
        d("mega9_sanddune_twinring", "Sand Dune Twin Ring", .frame, .doubleRing, 0, 50, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)]),
        d("mega9_sanddune_ticks", "Sand Dune Tick Crown", .frame, .ticks, 0, 80, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)]),
        d("mega9_sanddune_glow", "Sand Dune Glow", .aura, .auraGlow, 0, 120, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)]),
        d("mega9_sanddune_rays", "Sand Dune Rays", .aura, .auraRays, 0, 0, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)]),
        d("mega9_sanddune_halo", "Sand Dune Halo", .cosmic, .halo, 0, 50, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)], glyph: "sparkle"),
        d("mega9_sanddune_orbit", "Sand Dune Orbit", .cosmic, .orbit, 0, 80, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)], glyph: "circle.fill"),
        d("mega9_sanddune_twinkle", "Sand Dune Twinkle", .cosmic, .twinkle, 0, 120, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)], glyph: "star.fill"),
        d("mega9_sanddune_drift", "Sand Dune Drift", .weather, .fall, 0, 0, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)], glyph: "snowflake"),
        d("mega9_sanddune_glyphs", "Sand Dune Glyphs", .arcane, .glyphOrbit, 0, 50, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)], glyph: "sparkles"),
        d("mega9_sanddune_crystal", "Sand Dune Crystal", .treasure, .crystal, 0, 80, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)], glyph: "diamond.fill"),
        d("mega9_sanddune_ribbons", "Sand Dune Ribbons", .seasonal, .auraRibbons, 0, 120, [Color(red: 0.95, green: 0.80, blue: 0.50), Color(red: 0.80, green: 0.60, blue: 0.30)]),
        d("mega9_lavenderhaze_ring", "Lavender Haze Ring", .frame, .ring, 0, 0, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)]),
        d("mega9_lavenderhaze_twinring", "Lavender Haze Twin Ring", .frame, .doubleRing, 0, 50, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)]),
        d("mega9_lavenderhaze_ticks", "Lavender Haze Tick Crown", .frame, .ticks, 0, 80, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)]),
        d("mega9_lavenderhaze_glow", "Lavender Haze Glow", .aura, .auraGlow, 0, 120, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)]),
        d("mega9_lavenderhaze_rays", "Lavender Haze Rays", .aura, .auraRays, 0, 0, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)]),
        d("mega9_lavenderhaze_halo", "Lavender Haze Halo", .cosmic, .halo, 0, 50, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)], glyph: "sparkle"),
        d("mega9_lavenderhaze_orbit", "Lavender Haze Orbit", .cosmic, .orbit, 0, 80, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)], glyph: "circle.fill"),
        d("mega9_lavenderhaze_twinkle", "Lavender Haze Twinkle", .cosmic, .twinkle, 0, 120, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)], glyph: "star.fill"),
        d("mega9_lavenderhaze_drift", "Lavender Haze Drift", .weather, .fall, 0, 0, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)], glyph: "snowflake"),
        d("mega9_lavenderhaze_glyphs", "Lavender Haze Glyphs", .arcane, .glyphOrbit, 0, 50, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)], glyph: "sparkles"),
        d("mega9_lavenderhaze_crystal", "Lavender Haze Crystal", .treasure, .crystal, 0, 80, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)], glyph: "diamond.fill"),
        d("mega9_lavenderhaze_ribbons", "Lavender Haze Ribbons", .seasonal, .auraRibbons, 0, 120, [Color(red: 0.75, green: 0.70, blue: 1.00), Color(red: 0.55, green: 0.45, blue: 0.95)]),
        d("mega9_peachsorbet_ring", "Peach Sorbet Ring", .frame, .ring, 0, 0, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)]),
        d("mega9_peachsorbet_twinring", "Peach Sorbet Twin Ring", .frame, .doubleRing, 0, 50, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)]),
        d("mega9_peachsorbet_ticks", "Peach Sorbet Tick Crown", .frame, .ticks, 0, 80, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)]),
        d("mega9_peachsorbet_glow", "Peach Sorbet Glow", .aura, .auraGlow, 0, 120, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)]),
        d("mega9_peachsorbet_rays", "Peach Sorbet Rays", .aura, .auraRays, 0, 0, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)]),
        d("mega9_peachsorbet_halo", "Peach Sorbet Halo", .cosmic, .halo, 0, 50, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)], glyph: "sparkle"),
        d("mega9_peachsorbet_orbit", "Peach Sorbet Orbit", .cosmic, .orbit, 0, 80, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)], glyph: "circle.fill"),
        d("mega9_peachsorbet_twinkle", "Peach Sorbet Twinkle", .cosmic, .twinkle, 0, 120, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)], glyph: "star.fill"),
        d("mega9_peachsorbet_drift", "Peach Sorbet Drift", .weather, .fall, 0, 0, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)], glyph: "snowflake"),
        d("mega9_peachsorbet_glyphs", "Peach Sorbet Glyphs", .arcane, .glyphOrbit, 0, 50, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)], glyph: "sparkles"),
        d("mega9_peachsorbet_crystal", "Peach Sorbet Crystal", .treasure, .crystal, 0, 80, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)], glyph: "diamond.fill"),
        d("mega9_peachsorbet_ribbons", "Peach Sorbet Ribbons", .seasonal, .auraRibbons, 0, 120, [Color(red: 1.00, green: 0.75, blue: 0.60), Color(red: 1.00, green: 0.55, blue: 0.45)]),
        d("mega9_slatestorm_ring", "Slate Storm Ring", .frame, .ring, 0, 0, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)]),
        d("mega9_slatestorm_twinring", "Slate Storm Twin Ring", .frame, .doubleRing, 0, 50, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)]),
        d("mega9_slatestorm_ticks", "Slate Storm Tick Crown", .frame, .ticks, 0, 80, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)]),
        d("mega9_slatestorm_glow", "Slate Storm Glow", .aura, .auraGlow, 0, 120, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)]),
        d("mega9_slatestorm_rays", "Slate Storm Rays", .aura, .auraRays, 0, 0, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)]),
        d("mega9_slatestorm_halo", "Slate Storm Halo", .cosmic, .halo, 0, 50, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)], glyph: "sparkle"),
        d("mega9_slatestorm_orbit", "Slate Storm Orbit", .cosmic, .orbit, 0, 80, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)], glyph: "circle.fill"),
        d("mega9_slatestorm_twinkle", "Slate Storm Twinkle", .cosmic, .twinkle, 0, 120, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)], glyph: "star.fill"),
        d("mega9_slatestorm_drift", "Slate Storm Drift", .weather, .fall, 0, 0, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)], glyph: "snowflake"),
        d("mega9_slatestorm_glyphs", "Slate Storm Glyphs", .arcane, .glyphOrbit, 0, 50, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)], glyph: "sparkles"),
        d("mega9_slatestorm_crystal", "Slate Storm Crystal", .treasure, .crystal, 0, 80, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)], glyph: "diamond.fill"),
        d("mega9_slatestorm_ribbons", "Slate Storm Ribbons", .seasonal, .auraRibbons, 0, 120, [Color(red: 0.65, green: 0.70, blue: 0.80), Color(red: 0.40, green: 0.45, blue: 0.55)]),
        d("mega9_nebuladrift_ring", "Nebula Drift Ring", .frame, .ring, 1, 240, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega9_nebuladrift_twinring", "Nebula Drift Twin Ring", .frame, .doubleRing, 1, 255, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega9_nebuladrift_ticks", "Nebula Drift Tick Crown", .frame, .ticks, 1, 270, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega9_nebuladrift_glow", "Nebula Drift Glow", .aura, .auraGlow, 1, 285, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega9_nebuladrift_rays", "Nebula Drift Rays", .aura, .auraRays, 1, 300, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega9_nebuladrift_halo", "Nebula Drift Halo", .cosmic, .halo, 1, 315, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "sparkle"),
        d("mega9_nebuladrift_orbit", "Nebula Drift Orbit", .cosmic, .orbit, 1, 330, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "circle.fill"),
        d("mega9_nebuladrift_twinkle", "Nebula Drift Twinkle", .cosmic, .twinkle, 1, 345, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "star.fill"),
        d("mega9_nebuladrift_drift", "Nebula Drift Drift", .weather, .fall, 1, 360, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "snowflake"),
        d("mega9_nebuladrift_glyphs", "Nebula Drift Glyphs", .arcane, .glyphOrbit, 1, 375, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "sparkles"),
        d("mega9_nebuladrift_crystal", "Nebula Drift Crystal", .treasure, .crystal, 1, 390, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "diamond.fill"),
        d("mega9_nebuladrift_ribbons", "Nebula Drift Ribbons", .seasonal, .auraRibbons, 1, 405, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega9_lagoonpearl_ring", "Lagoon Pearl Ring", .frame, .ring, 1, 240, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega9_lagoonpearl_twinring", "Lagoon Pearl Twin Ring", .frame, .doubleRing, 1, 255, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega9_lagoonpearl_ticks", "Lagoon Pearl Tick Crown", .frame, .ticks, 1, 270, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega9_lagoonpearl_glow", "Lagoon Pearl Glow", .aura, .auraGlow, 1, 285, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega9_lagoonpearl_rays", "Lagoon Pearl Rays", .aura, .auraRays, 1, 300, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega9_lagoonpearl_halo", "Lagoon Pearl Halo", .cosmic, .halo, 1, 315, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "sparkle"),
        d("mega9_lagoonpearl_orbit", "Lagoon Pearl Orbit", .cosmic, .orbit, 1, 330, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "circle.fill"),
        d("mega9_lagoonpearl_twinkle", "Lagoon Pearl Twinkle", .cosmic, .twinkle, 1, 345, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "star.fill"),
        d("mega9_lagoonpearl_drift", "Lagoon Pearl Drift", .weather, .fall, 1, 360, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "snowflake"),
        d("mega9_lagoonpearl_glyphs", "Lagoon Pearl Glyphs", .arcane, .glyphOrbit, 1, 375, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "sparkles"),
        d("mega9_lagoonpearl_crystal", "Lagoon Pearl Crystal", .treasure, .crystal, 1, 390, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "diamond.fill"),
        d("mega9_lagoonpearl_ribbons", "Lagoon Pearl Ribbons", .seasonal, .auraRibbons, 1, 405, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega9_crimsonvelvet_ring", "Crimson Velvet Ring", .frame, .ring, 1, 240, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega9_crimsonvelvet_twinring", "Crimson Velvet Twin Ring", .frame, .doubleRing, 1, 255, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega9_crimsonvelvet_ticks", "Crimson Velvet Tick Crown", .frame, .ticks, 1, 270, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega9_crimsonvelvet_glow", "Crimson Velvet Glow", .aura, .auraGlow, 1, 285, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega9_crimsonvelvet_rays", "Crimson Velvet Rays", .aura, .auraRays, 1, 300, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega9_crimsonvelvet_halo", "Crimson Velvet Halo", .cosmic, .halo, 1, 315, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "sparkle"),
        d("mega9_crimsonvelvet_orbit", "Crimson Velvet Orbit", .cosmic, .orbit, 1, 330, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "circle.fill"),
        d("mega9_crimsonvelvet_twinkle", "Crimson Velvet Twinkle", .cosmic, .twinkle, 1, 345, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "star.fill"),
        d("mega9_crimsonvelvet_drift", "Crimson Velvet Drift", .weather, .fall, 1, 360, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "snowflake"),
        d("mega9_crimsonvelvet_glyphs", "Crimson Velvet Glyphs", .arcane, .glyphOrbit, 1, 375, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "sparkles"),
        d("mega9_crimsonvelvet_crystal", "Crimson Velvet Crystal", .treasure, .crystal, 1, 390, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "diamond.fill"),
        d("mega9_crimsonvelvet_ribbons", "Crimson Velvet Ribbons", .seasonal, .auraRibbons, 1, 405, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega9_goldenhour_ring", "Golden Hour Ring", .frame, .ring, 1, 240, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega9_goldenhour_twinring", "Golden Hour Twin Ring", .frame, .doubleRing, 1, 255, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega9_goldenhour_ticks", "Golden Hour Tick Crown", .frame, .ticks, 1, 270, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega9_goldenhour_glow", "Golden Hour Glow", .aura, .auraGlow, 1, 285, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega9_goldenhour_rays", "Golden Hour Rays", .aura, .auraRays, 1, 300, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega9_goldenhour_halo", "Golden Hour Halo", .cosmic, .halo, 1, 315, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "sparkle"),
        d("mega9_goldenhour_orbit", "Golden Hour Orbit", .cosmic, .orbit, 1, 330, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "circle.fill"),
        d("mega9_goldenhour_twinkle", "Golden Hour Twinkle", .cosmic, .twinkle, 1, 345, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "star.fill"),
        d("mega9_goldenhour_drift", "Golden Hour Drift", .weather, .fall, 1, 360, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "snowflake"),
        d("mega9_goldenhour_glyphs", "Golden Hour Glyphs", .arcane, .glyphOrbit, 1, 375, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "sparkles"),
        d("mega9_goldenhour_crystal", "Golden Hour Crystal", .treasure, .crystal, 1, 390, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "diamond.fill"),
        d("mega9_goldenhour_ribbons", "Golden Hour Ribbons", .seasonal, .auraRibbons, 1, 405, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega9_jadeempire_ring", "Jade Empire Ring", .frame, .ring, 1, 240, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega9_jadeempire_twinring", "Jade Empire Twin Ring", .frame, .doubleRing, 1, 255, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega9_jadeempire_ticks", "Jade Empire Tick Crown", .frame, .ticks, 1, 270, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega9_jadeempire_glow", "Jade Empire Glow", .aura, .auraGlow, 1, 285, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega9_jadeempire_rays", "Jade Empire Rays", .aura, .auraRays, 1, 300, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega9_jadeempire_halo", "Jade Empire Halo", .cosmic, .halo, 1, 315, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "sparkle"),
        d("mega9_jadeempire_orbit", "Jade Empire Orbit", .cosmic, .orbit, 1, 330, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "circle.fill"),
        d("mega9_jadeempire_twinkle", "Jade Empire Twinkle", .cosmic, .twinkle, 1, 345, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "star.fill"),
        d("mega9_jadeempire_drift", "Jade Empire Drift", .weather, .fall, 1, 360, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "snowflake"),
        d("mega9_jadeempire_glyphs", "Jade Empire Glyphs", .arcane, .glyphOrbit, 1, 375, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "sparkles"),
        d("mega9_jadeempire_crystal", "Jade Empire Crystal", .treasure, .crystal, 1, 390, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "diamond.fill"),
        d("mega9_jadeempire_ribbons", "Jade Empire Ribbons", .seasonal, .auraRibbons, 1, 405, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega9_indigowave_ring", "Indigo Wave Ring", .frame, .ring, 1, 240, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega9_indigowave_twinring", "Indigo Wave Twin Ring", .frame, .doubleRing, 1, 255, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega9_indigowave_ticks", "Indigo Wave Tick Crown", .frame, .ticks, 1, 270, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega9_indigowave_glow", "Indigo Wave Glow", .aura, .auraGlow, 1, 285, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega9_indigowave_rays", "Indigo Wave Rays", .aura, .auraRays, 1, 300, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega9_indigowave_halo", "Indigo Wave Halo", .cosmic, .halo, 1, 315, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "sparkle"),
        d("mega9_indigowave_orbit", "Indigo Wave Orbit", .cosmic, .orbit, 1, 330, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "circle.fill"),
        d("mega9_indigowave_twinkle", "Indigo Wave Twinkle", .cosmic, .twinkle, 1, 345, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "star.fill"),
        d("mega9_indigowave_drift", "Indigo Wave Drift", .weather, .fall, 1, 360, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "snowflake"),
        d("mega9_indigowave_glyphs", "Indigo Wave Glyphs", .arcane, .glyphOrbit, 1, 375, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "sparkles"),
        d("mega9_indigowave_crystal", "Indigo Wave Crystal", .treasure, .crystal, 1, 390, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "diamond.fill"),
        d("mega9_indigowave_ribbons", "Indigo Wave Ribbons", .seasonal, .auraRibbons, 1, 405, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega9_rosequartz_ring", "Rose Quartz Ring", .frame, .ring, 1, 240, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)]),
        d("mega9_rosequartz_twinring", "Rose Quartz Twin Ring", .frame, .doubleRing, 1, 255, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)]),
        d("mega9_rosequartz_ticks", "Rose Quartz Tick Crown", .frame, .ticks, 1, 270, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)]),
        d("mega9_rosequartz_glow", "Rose Quartz Glow", .aura, .auraGlow, 1, 285, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)]),
        d("mega9_rosequartz_rays", "Rose Quartz Rays", .aura, .auraRays, 1, 300, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)]),
        d("mega9_rosequartz_halo", "Rose Quartz Halo", .cosmic, .halo, 1, 315, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)], glyph: "sparkle"),
        d("mega9_rosequartz_orbit", "Rose Quartz Orbit", .cosmic, .orbit, 1, 330, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)], glyph: "circle.fill"),
        d("mega9_rosequartz_twinkle", "Rose Quartz Twinkle", .cosmic, .twinkle, 1, 345, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)], glyph: "star.fill"),
        d("mega9_rosequartz_drift", "Rose Quartz Drift", .weather, .fall, 1, 360, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)], glyph: "snowflake"),
        d("mega9_rosequartz_glyphs", "Rose Quartz Glyphs", .arcane, .glyphOrbit, 1, 375, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)], glyph: "sparkles"),
        d("mega9_rosequartz_crystal", "Rose Quartz Crystal", .treasure, .crystal, 1, 390, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)], glyph: "diamond.fill"),
        d("mega9_rosequartz_ribbons", "Rose Quartz Ribbons", .seasonal, .auraRibbons, 1, 405, [Color(red: 1.00, green: 0.60, blue: 0.75), Color(red: 0.95, green: 0.40, blue: 0.65)]),
        d("mega9_forestspirit_ring", "Forest Spirit Ring", .frame, .ring, 1, 240, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)]),
        d("mega9_forestspirit_twinring", "Forest Spirit Twin Ring", .frame, .doubleRing, 1, 255, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)]),
        d("mega9_forestspirit_ticks", "Forest Spirit Tick Crown", .frame, .ticks, 1, 270, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)]),
        d("mega9_forestspirit_glow", "Forest Spirit Glow", .aura, .auraGlow, 1, 285, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)]),
        d("mega9_forestspirit_rays", "Forest Spirit Rays", .aura, .auraRays, 1, 300, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)]),
        d("mega9_forestspirit_halo", "Forest Spirit Halo", .cosmic, .halo, 1, 315, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)], glyph: "sparkle"),
        d("mega9_forestspirit_orbit", "Forest Spirit Orbit", .cosmic, .orbit, 1, 330, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)], glyph: "circle.fill"),
        d("mega9_forestspirit_twinkle", "Forest Spirit Twinkle", .cosmic, .twinkle, 1, 345, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)], glyph: "star.fill"),
        d("mega9_forestspirit_drift", "Forest Spirit Drift", .weather, .fall, 1, 360, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)], glyph: "snowflake"),
        d("mega9_forestspirit_glyphs", "Forest Spirit Glyphs", .arcane, .glyphOrbit, 1, 375, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)], glyph: "sparkles"),
        d("mega9_forestspirit_crystal", "Forest Spirit Crystal", .treasure, .crystal, 1, 390, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)], glyph: "diamond.fill"),
        d("mega9_forestspirit_ribbons", "Forest Spirit Ribbons", .seasonal, .auraRibbons, 1, 405, [Color(red: 0.50, green: 0.90, blue: 0.50), Color(red: 0.20, green: 0.60, blue: 0.35)]),
        d("mega9_solarflare_ring", "Solar Flare Ring", .frame, .ring, 2, 520, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega9_solarflare_twinring", "Solar Flare Twin Ring", .frame, .doubleRing, 2, 545, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega9_solarflare_ticks", "Solar Flare Tick Crown", .frame, .ticks, 2, 570, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega9_solarflare_glow", "Solar Flare Glow", .aura, .auraGlow, 2, 595, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega9_solarflare_rays", "Solar Flare Rays", .aura, .auraRays, 2, 620, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega9_solarflare_halo", "Solar Flare Halo", .cosmic, .halo, 2, 645, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "sparkle"),
        d("mega9_solarflare_orbit", "Solar Flare Orbit", .cosmic, .orbit, 2, 670, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "circle.fill"),
        d("mega9_solarflare_twinkle", "Solar Flare Twinkle", .cosmic, .twinkle, 2, 695, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "star.fill"),
        d("mega9_solarflare_drift", "Solar Flare Drift", .weather, .fall, 2, 720, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "snowflake"),
        d("mega9_solarflare_glyphs", "Solar Flare Glyphs", .arcane, .glyphOrbit, 2, 745, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "sparkles"),
        d("mega9_solarflare_crystal", "Solar Flare Crystal", .treasure, .crystal, 2, 770, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "diamond.fill"),
        d("mega9_solarflare_ribbons", "Solar Flare Ribbons", .seasonal, .auraRibbons, 2, 795, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega9_auroracrown_ring", "Aurora Crown Ring", .frame, .ring, 2, 520, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega9_auroracrown_twinring", "Aurora Crown Twin Ring", .frame, .doubleRing, 2, 545, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega9_auroracrown_ticks", "Aurora Crown Tick Crown", .frame, .ticks, 2, 570, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega9_auroracrown_glow", "Aurora Crown Glow", .aura, .auraGlow, 2, 595, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega9_auroracrown_rays", "Aurora Crown Rays", .aura, .auraRays, 2, 620, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega9_auroracrown_halo", "Aurora Crown Halo", .cosmic, .halo, 2, 645, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "sparkle"),
        d("mega9_auroracrown_orbit", "Aurora Crown Orbit", .cosmic, .orbit, 2, 670, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "circle.fill"),
        d("mega9_auroracrown_twinkle", "Aurora Crown Twinkle", .cosmic, .twinkle, 2, 695, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "star.fill"),
        d("mega9_auroracrown_drift", "Aurora Crown Drift", .weather, .fall, 2, 720, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "snowflake"),
        d("mega9_auroracrown_glyphs", "Aurora Crown Glyphs", .arcane, .glyphOrbit, 2, 745, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "sparkles"),
        d("mega9_auroracrown_crystal", "Aurora Crown Crystal", .treasure, .crystal, 2, 770, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "diamond.fill"),
        d("mega9_auroracrown_ribbons", "Aurora Crown Ribbons", .seasonal, .auraRibbons, 2, 795, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega9_midnightvelvet_ring", "Midnight Velvet Ring", .frame, .ring, 2, 520, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega9_midnightvelvet_twinring", "Midnight Velvet Twin Ring", .frame, .doubleRing, 2, 545, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega9_midnightvelvet_ticks", "Midnight Velvet Tick Crown", .frame, .ticks, 2, 570, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega9_midnightvelvet_glow", "Midnight Velvet Glow", .aura, .auraGlow, 2, 595, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega9_midnightvelvet_rays", "Midnight Velvet Rays", .aura, .auraRays, 2, 620, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega9_midnightvelvet_halo", "Midnight Velvet Halo", .cosmic, .halo, 2, 645, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "sparkle"),
        d("mega9_midnightvelvet_orbit", "Midnight Velvet Orbit", .cosmic, .orbit, 2, 670, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "circle.fill"),
        d("mega9_midnightvelvet_twinkle", "Midnight Velvet Twinkle", .cosmic, .twinkle, 2, 695, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "star.fill"),
        d("mega9_midnightvelvet_drift", "Midnight Velvet Drift", .weather, .fall, 2, 720, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "snowflake"),
        d("mega9_midnightvelvet_glyphs", "Midnight Velvet Glyphs", .arcane, .glyphOrbit, 2, 745, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "sparkles"),
        d("mega9_midnightvelvet_crystal", "Midnight Velvet Crystal", .treasure, .crystal, 2, 770, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "diamond.fill"),
        d("mega9_midnightvelvet_ribbons", "Midnight Velvet Ribbons", .seasonal, .auraRibbons, 2, 795, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega9_plasmaheart_ring", "Plasma Heart Ring", .frame, .ring, 2, 520, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega9_plasmaheart_twinring", "Plasma Heart Twin Ring", .frame, .doubleRing, 2, 545, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega9_plasmaheart_ticks", "Plasma Heart Tick Crown", .frame, .ticks, 2, 570, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega9_plasmaheart_glow", "Plasma Heart Glow", .aura, .auraGlow, 2, 595, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega9_plasmaheart_rays", "Plasma Heart Rays", .aura, .auraRays, 2, 620, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega9_plasmaheart_halo", "Plasma Heart Halo", .cosmic, .halo, 2, 645, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "sparkle"),
        d("mega9_plasmaheart_orbit", "Plasma Heart Orbit", .cosmic, .orbit, 2, 670, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "circle.fill"),
        d("mega9_plasmaheart_twinkle", "Plasma Heart Twinkle", .cosmic, .twinkle, 2, 695, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "star.fill"),
        d("mega9_plasmaheart_drift", "Plasma Heart Drift", .weather, .fall, 2, 720, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "snowflake"),
        d("mega9_plasmaheart_glyphs", "Plasma Heart Glyphs", .arcane, .glyphOrbit, 2, 745, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "sparkles"),
        d("mega9_plasmaheart_crystal", "Plasma Heart Crystal", .treasure, .crystal, 2, 770, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "diamond.fill"),
        d("mega9_plasmaheart_ribbons", "Plasma Heart Ribbons", .seasonal, .auraRibbons, 2, 795, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega9_glacierking_ring", "Glacier King Ring", .frame, .ring, 2, 520, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega9_glacierking_twinring", "Glacier King Twin Ring", .frame, .doubleRing, 2, 545, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega9_glacierking_ticks", "Glacier King Tick Crown", .frame, .ticks, 2, 570, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega9_glacierking_glow", "Glacier King Glow", .aura, .auraGlow, 2, 595, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega9_glacierking_rays", "Glacier King Rays", .aura, .auraRays, 2, 620, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega9_glacierking_halo", "Glacier King Halo", .cosmic, .halo, 2, 645, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "sparkle"),
        d("mega9_glacierking_orbit", "Glacier King Orbit", .cosmic, .orbit, 2, 670, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "circle.fill"),
        d("mega9_glacierking_twinkle", "Glacier King Twinkle", .cosmic, .twinkle, 2, 695, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "star.fill"),
        d("mega9_glacierking_drift", "Glacier King Drift", .weather, .fall, 2, 720, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "snowflake"),
        d("mega9_glacierking_glyphs", "Glacier King Glyphs", .arcane, .glyphOrbit, 2, 745, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "sparkles"),
        d("mega9_glacierking_crystal", "Glacier King Crystal", .treasure, .crystal, 2, 770, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "diamond.fill"),
        d("mega9_glacierking_ribbons", "Glacier King Ribbons", .seasonal, .auraRibbons, 2, 795, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega9_phoenixash_ring", "Phoenix Ash Ring", .frame, .ring, 2, 520, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega9_phoenixash_twinring", "Phoenix Ash Twin Ring", .frame, .doubleRing, 2, 545, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega9_phoenixash_ticks", "Phoenix Ash Tick Crown", .frame, .ticks, 2, 570, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega9_phoenixash_glow", "Phoenix Ash Glow", .aura, .auraGlow, 2, 595, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega9_phoenixash_rays", "Phoenix Ash Rays", .aura, .auraRays, 2, 620, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega9_phoenixash_halo", "Phoenix Ash Halo", .cosmic, .halo, 2, 645, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "sparkle"),
        d("mega9_phoenixash_orbit", "Phoenix Ash Orbit", .cosmic, .orbit, 2, 670, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "circle.fill"),
        d("mega9_phoenixash_twinkle", "Phoenix Ash Twinkle", .cosmic, .twinkle, 2, 695, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "star.fill"),
        d("mega9_phoenixash_drift", "Phoenix Ash Drift", .weather, .fall, 2, 720, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "snowflake"),
        d("mega9_phoenixash_glyphs", "Phoenix Ash Glyphs", .arcane, .glyphOrbit, 2, 745, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "sparkles"),
        d("mega9_phoenixash_crystal", "Phoenix Ash Crystal", .treasure, .crystal, 2, 770, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "diamond.fill"),
        d("mega9_phoenixash_ribbons", "Phoenix Ash Ribbons", .seasonal, .auraRibbons, 2, 795, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega9_eclipsecrown_ring", "Eclipse Crown Ring", .frame, .ring, 3, 880, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega9_eclipsecrown_twinring", "Eclipse Crown Twin Ring", .frame, .doubleRing, 3, 940, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega9_eclipsecrown_ticks", "Eclipse Crown Tick Crown", .frame, .ticks, 3, 1000, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega9_eclipsecrown_glow", "Eclipse Crown Glow", .aura, .auraGlow, 3, 1060, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega9_eclipsecrown_rays", "Eclipse Crown Rays", .aura, .auraRays, 3, 1120, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega9_eclipsecrown_halo", "Eclipse Crown Halo", .cosmic, .halo, 3, 1180, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "sparkle"),
        d("mega9_eclipsecrown_orbit", "Eclipse Crown Orbit", .cosmic, .orbit, 3, 1240, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "circle.fill"),
        d("mega9_eclipsecrown_twinkle", "Eclipse Crown Twinkle", .cosmic, .twinkle, 3, 1300, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "star.fill"),
        d("mega9_eclipsecrown_drift", "Eclipse Crown Drift", .weather, .fall, 3, 1360, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "snowflake"),
        d("mega9_eclipsecrown_glyphs", "Eclipse Crown Glyphs", .arcane, .glyphOrbit, 3, 1420, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "sparkles"),
        d("mega9_eclipsecrown_crystal", "Eclipse Crown Crystal", .treasure, .crystal, 3, 1480, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "diamond.fill"),
        d("mega9_eclipsecrown_ribbons", "Eclipse Crown Ribbons", .seasonal, .auraRibbons, 3, 1540, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega9_voidmonarch_ring", "Void Monarch Ring", .frame, .ring, 3, 880, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega9_voidmonarch_twinring", "Void Monarch Twin Ring", .frame, .doubleRing, 3, 940, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega9_voidmonarch_ticks", "Void Monarch Tick Crown", .frame, .ticks, 3, 1000, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega9_voidmonarch_glow", "Void Monarch Glow", .aura, .auraGlow, 3, 1060, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega9_voidmonarch_rays", "Void Monarch Rays", .aura, .auraRays, 3, 1120, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega9_voidmonarch_halo", "Void Monarch Halo", .cosmic, .halo, 3, 1180, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "sparkle"),
        d("mega9_voidmonarch_orbit", "Void Monarch Orbit", .cosmic, .orbit, 3, 1240, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "circle.fill"),
        d("mega9_voidmonarch_twinkle", "Void Monarch Twinkle", .cosmic, .twinkle, 3, 1300, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "star.fill"),
        d("mega9_voidmonarch_drift", "Void Monarch Drift", .weather, .fall, 3, 1360, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "snowflake"),
        d("mega9_voidmonarch_glyphs", "Void Monarch Glyphs", .arcane, .glyphOrbit, 3, 1420, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "sparkles"),
        d("mega9_voidmonarch_crystal", "Void Monarch Crystal", .treasure, .crystal, 3, 1480, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "diamond.fill"),
        d("mega9_voidmonarch_ribbons", "Void Monarch Ribbons", .seasonal, .auraRibbons, 3, 1540, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega9_starforge_ring", "Starforge Ring", .frame, .ring, 3, 880, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega9_starforge_twinring", "Starforge Twin Ring", .frame, .doubleRing, 3, 940, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega9_starforge_ticks", "Starforge Tick Crown", .frame, .ticks, 3, 1000, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega9_starforge_glow", "Starforge Glow", .aura, .auraGlow, 3, 1060, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega9_starforge_rays", "Starforge Rays", .aura, .auraRays, 3, 1120, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega9_starforge_halo", "Starforge Halo", .cosmic, .halo, 3, 1180, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "sparkle"),
        d("mega9_starforge_orbit", "Starforge Orbit", .cosmic, .orbit, 3, 1240, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "circle.fill"),
        d("mega9_starforge_twinkle", "Starforge Twinkle", .cosmic, .twinkle, 3, 1300, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "star.fill"),
        d("mega9_starforge_drift", "Starforge Drift", .weather, .fall, 3, 1360, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "snowflake"),
        d("mega9_starforge_glyphs", "Starforge Glyphs", .arcane, .glyphOrbit, 3, 1420, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "sparkles"),
        d("mega9_starforge_crystal", "Starforge Crystal", .treasure, .crystal, 3, 1480, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "diamond.fill"),
        d("mega9_starforge_ribbons", "Starforge Ribbons", .seasonal, .auraRibbons, 3, 1540, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega9_omegadawn_ring", "Omega Dawn Ring", .frame, .ring, 3, 880, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("mega9_omegadawn_twinring", "Omega Dawn Twin Ring", .frame, .doubleRing, 3, 940, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("mega9_omegadawn_ticks", "Omega Dawn Tick Crown", .frame, .ticks, 3, 1000, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("mega9_omegadawn_glow", "Omega Dawn Glow", .aura, .auraGlow, 3, 1060, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("mega9_omegadawn_rays", "Omega Dawn Rays", .aura, .auraRays, 3, 1120, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("mega9_omegadawn_halo", "Omega Dawn Halo", .cosmic, .halo, 3, 1180, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "sparkle"),
        d("mega9_omegadawn_orbit", "Omega Dawn Orbit", .cosmic, .orbit, 3, 1240, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "circle.fill"),
        d("mega9_omegadawn_twinkle", "Omega Dawn Twinkle", .cosmic, .twinkle, 3, 1300, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "star.fill"),
        d("mega9_omegadawn_drift", "Omega Dawn Drift", .weather, .fall, 3, 1360, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "snowflake"),
        d("mega9_omegadawn_glyphs", "Omega Dawn Glyphs", .arcane, .glyphOrbit, 3, 1420, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "sparkles"),
        d("mega9_omegadawn_crystal", "Omega Dawn Crystal", .treasure, .crystal, 3, 1480, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "diamond.fill"),
        d("mega9_omegadawn_ribbons", "Omega Dawn Ribbons", .seasonal, .auraRibbons, 3, 1540, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        // ---- 11.0.0 PRISM wave: 120 premium avatar dekoracio (20 paletta x 6 uj stilus) ----
        d("mega11_emberglass_prismring", "Ember Glass Prism Ring", .frame, .prismRing, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega11_emberglass_planetorbit", "Ember Glass Planet Orbit", .cosmic, .planetOrbit, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "circle.fill"),
        d("mega11_emberglass_phoenixring", "Ember Glass Phoenix Wreath", .arcane, .phoenixRing, 0, 80, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "flame.fill"),
        d("mega11_emberglass_frostcrown", "Ember Glass Frost Crown", .frame, .frostCrown, 0, 120, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)], glyph: "snowflake"),
        d("mega11_emberglass_eclipsevoid", "Ember Glass Eclipse Void", .cosmic, .eclipseVoid, 0, 0, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega11_emberglass_aurorahalo", "Ember Glass Aurora Halo", .aura, .auroraHalo, 0, 50, [Color(red: 1.00, green: 0.55, blue: 0.25), Color(red: 0.85, green: 0.20, blue: 0.10)]),
        d("mega11_oceanmist_prismring", "Ocean Mist Prism Ring", .frame, .prismRing, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega11_oceanmist_planetorbit", "Ocean Mist Planet Orbit", .cosmic, .planetOrbit, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "circle.fill"),
        d("mega11_oceanmist_phoenixring", "Ocean Mist Phoenix Wreath", .arcane, .phoenixRing, 0, 80, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "flame.fill"),
        d("mega11_oceanmist_frostcrown", "Ocean Mist Frost Crown", .frame, .frostCrown, 0, 120, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)], glyph: "snowflake"),
        d("mega11_oceanmist_eclipsevoid", "Ocean Mist Eclipse Void", .cosmic, .eclipseVoid, 0, 0, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega11_oceanmist_aurorahalo", "Ocean Mist Aurora Halo", .aura, .auroraHalo, 0, 50, [Color(red: 0.35, green: 0.85, blue: 1.00), Color(red: 0.20, green: 0.45, blue: 0.90)]),
        d("mega11_sakurasilk_prismring", "Sakura Silk Prism Ring", .frame, .prismRing, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega11_sakurasilk_planetorbit", "Sakura Silk Planet Orbit", .cosmic, .planetOrbit, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "circle.fill"),
        d("mega11_sakurasilk_phoenixring", "Sakura Silk Phoenix Wreath", .arcane, .phoenixRing, 0, 80, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "flame.fill"),
        d("mega11_sakurasilk_frostcrown", "Sakura Silk Frost Crown", .frame, .frostCrown, 0, 120, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)], glyph: "snowflake"),
        d("mega11_sakurasilk_eclipsevoid", "Sakura Silk Eclipse Void", .cosmic, .eclipseVoid, 0, 0, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega11_sakurasilk_aurorahalo", "Sakura Silk Aurora Halo", .aura, .auroraHalo, 0, 50, [Color(red: 1.00, green: 0.65, blue: 0.80), Color(red: 1.00, green: 0.45, blue: 0.60)]),
        d("mega11_mintmeadow_prismring", "Mint Meadow Prism Ring", .frame, .prismRing, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega11_mintmeadow_planetorbit", "Mint Meadow Planet Orbit", .cosmic, .planetOrbit, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "circle.fill"),
        d("mega11_mintmeadow_phoenixring", "Mint Meadow Phoenix Wreath", .arcane, .phoenixRing, 0, 80, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "flame.fill"),
        d("mega11_mintmeadow_frostcrown", "Mint Meadow Frost Crown", .frame, .frostCrown, 0, 120, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)], glyph: "snowflake"),
        d("mega11_mintmeadow_eclipsevoid", "Mint Meadow Eclipse Void", .cosmic, .eclipseVoid, 0, 0, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega11_mintmeadow_aurorahalo", "Mint Meadow Aurora Halo", .aura, .auroraHalo, 0, 50, [Color(red: 0.55, green: 1.00, blue: 0.80), Color(red: 0.25, green: 0.80, blue: 0.60)]),
        d("mega11_nebuladrift_prismring", "Nebula Drift Prism Ring", .frame, .prismRing, 1, 250, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega11_nebuladrift_planetorbit", "Nebula Drift Planet Orbit", .cosmic, .planetOrbit, 1, 265, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "circle.fill"),
        d("mega11_nebuladrift_phoenixring", "Nebula Drift Phoenix Wreath", .arcane, .phoenixRing, 1, 280, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "flame.fill"),
        d("mega11_nebuladrift_frostcrown", "Nebula Drift Frost Crown", .frame, .frostCrown, 1, 295, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)], glyph: "snowflake"),
        d("mega11_nebuladrift_eclipsevoid", "Nebula Drift Eclipse Void", .cosmic, .eclipseVoid, 1, 310, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega11_nebuladrift_aurorahalo", "Nebula Drift Aurora Halo", .aura, .auroraHalo, 1, 325, [Color(red: 0.70, green: 0.50, blue: 1.00), Color(red: 0.95, green: 0.50, blue: 0.90)]),
        d("mega11_lagoonpearl_prismring", "Lagoon Pearl Prism Ring", .frame, .prismRing, 1, 250, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega11_lagoonpearl_planetorbit", "Lagoon Pearl Planet Orbit", .cosmic, .planetOrbit, 1, 265, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "circle.fill"),
        d("mega11_lagoonpearl_phoenixring", "Lagoon Pearl Phoenix Wreath", .arcane, .phoenixRing, 1, 280, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "flame.fill"),
        d("mega11_lagoonpearl_frostcrown", "Lagoon Pearl Frost Crown", .frame, .frostCrown, 1, 295, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)], glyph: "snowflake"),
        d("mega11_lagoonpearl_eclipsevoid", "Lagoon Pearl Eclipse Void", .cosmic, .eclipseVoid, 1, 310, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega11_lagoonpearl_aurorahalo", "Lagoon Pearl Aurora Halo", .aura, .auroraHalo, 1, 325, [Color(red: 0.30, green: 0.95, blue: 0.85), Color(red: 0.35, green: 0.65, blue: 1.00)]),
        d("mega11_crimsonvelvet_prismring", "Crimson Velvet Prism Ring", .frame, .prismRing, 1, 250, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega11_crimsonvelvet_planetorbit", "Crimson Velvet Planet Orbit", .cosmic, .planetOrbit, 1, 265, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "circle.fill"),
        d("mega11_crimsonvelvet_phoenixring", "Crimson Velvet Phoenix Wreath", .arcane, .phoenixRing, 1, 280, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "flame.fill"),
        d("mega11_crimsonvelvet_frostcrown", "Crimson Velvet Frost Crown", .frame, .frostCrown, 1, 295, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)], glyph: "snowflake"),
        d("mega11_crimsonvelvet_eclipsevoid", "Crimson Velvet Eclipse Void", .cosmic, .eclipseVoid, 1, 310, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega11_crimsonvelvet_aurorahalo", "Crimson Velvet Aurora Halo", .aura, .auroraHalo, 1, 325, [Color(red: 1.00, green: 0.35, blue: 0.45), Color(red: 0.75, green: 0.15, blue: 0.30)]),
        d("mega11_goldenhour_prismring", "Golden Hour Prism Ring", .frame, .prismRing, 1, 250, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega11_goldenhour_planetorbit", "Golden Hour Planet Orbit", .cosmic, .planetOrbit, 1, 265, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "circle.fill"),
        d("mega11_goldenhour_phoenixring", "Golden Hour Phoenix Wreath", .arcane, .phoenixRing, 1, 280, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "flame.fill"),
        d("mega11_goldenhour_frostcrown", "Golden Hour Frost Crown", .frame, .frostCrown, 1, 295, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)], glyph: "snowflake"),
        d("mega11_goldenhour_eclipsevoid", "Golden Hour Eclipse Void", .cosmic, .eclipseVoid, 1, 310, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega11_goldenhour_aurorahalo", "Golden Hour Aurora Halo", .aura, .auroraHalo, 1, 325, [Color(red: 1.00, green: 0.80, blue: 0.35), Color(red: 1.00, green: 0.55, blue: 0.20)]),
        d("mega11_jadeempire_prismring", "Jade Empire Prism Ring", .frame, .prismRing, 1, 250, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega11_jadeempire_planetorbit", "Jade Empire Planet Orbit", .cosmic, .planetOrbit, 1, 265, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "circle.fill"),
        d("mega11_jadeempire_phoenixring", "Jade Empire Phoenix Wreath", .arcane, .phoenixRing, 1, 280, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "flame.fill"),
        d("mega11_jadeempire_frostcrown", "Jade Empire Frost Crown", .frame, .frostCrown, 1, 295, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)], glyph: "snowflake"),
        d("mega11_jadeempire_eclipsevoid", "Jade Empire Eclipse Void", .cosmic, .eclipseVoid, 1, 310, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega11_jadeempire_aurorahalo", "Jade Empire Aurora Halo", .aura, .auroraHalo, 1, 325, [Color(red: 0.35, green: 0.90, blue: 0.65), Color(red: 0.15, green: 0.65, blue: 0.45)]),
        d("mega11_indigowave_prismring", "Indigo Wave Prism Ring", .frame, .prismRing, 1, 250, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega11_indigowave_planetorbit", "Indigo Wave Planet Orbit", .cosmic, .planetOrbit, 1, 265, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "circle.fill"),
        d("mega11_indigowave_phoenixring", "Indigo Wave Phoenix Wreath", .arcane, .phoenixRing, 1, 280, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "flame.fill"),
        d("mega11_indigowave_frostcrown", "Indigo Wave Frost Crown", .frame, .frostCrown, 1, 295, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)], glyph: "snowflake"),
        d("mega11_indigowave_eclipsevoid", "Indigo Wave Eclipse Void", .cosmic, .eclipseVoid, 1, 310, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega11_indigowave_aurorahalo", "Indigo Wave Aurora Halo", .aura, .auroraHalo, 1, 325, [Color(red: 0.45, green: 0.55, blue: 1.00), Color(red: 0.30, green: 0.30, blue: 0.85)]),
        d("mega11_solarflare_prismring", "Solar Flare Prism Ring", .frame, .prismRing, 2, 520, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega11_solarflare_planetorbit", "Solar Flare Planet Orbit", .cosmic, .planetOrbit, 2, 545, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "circle.fill"),
        d("mega11_solarflare_phoenixring", "Solar Flare Phoenix Wreath", .arcane, .phoenixRing, 2, 570, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "flame.fill"),
        d("mega11_solarflare_frostcrown", "Solar Flare Frost Crown", .frame, .frostCrown, 2, 595, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)], glyph: "snowflake"),
        d("mega11_solarflare_eclipsevoid", "Solar Flare Eclipse Void", .cosmic, .eclipseVoid, 2, 620, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega11_solarflare_aurorahalo", "Solar Flare Aurora Halo", .aura, .auroraHalo, 2, 645, [Color(red: 1.00, green: 0.65, blue: 0.20), Color(red: 1.00, green: 0.30, blue: 0.15)]),
        d("mega11_auroracrown_prismring", "Aurora Crown Prism Ring", .frame, .prismRing, 2, 520, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega11_auroracrown_planetorbit", "Aurora Crown Planet Orbit", .cosmic, .planetOrbit, 2, 545, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "circle.fill"),
        d("mega11_auroracrown_phoenixring", "Aurora Crown Phoenix Wreath", .arcane, .phoenixRing, 2, 570, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "flame.fill"),
        d("mega11_auroracrown_frostcrown", "Aurora Crown Frost Crown", .frame, .frostCrown, 2, 595, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)], glyph: "snowflake"),
        d("mega11_auroracrown_eclipsevoid", "Aurora Crown Eclipse Void", .cosmic, .eclipseVoid, 2, 620, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega11_auroracrown_aurorahalo", "Aurora Crown Aurora Halo", .aura, .auroraHalo, 2, 645, [Color(red: 0.40, green: 1.00, blue: 0.85), Color(red: 0.65, green: 0.50, blue: 1.00)]),
        d("mega11_midnightvelvet_prismring", "Midnight Velvet Prism Ring", .frame, .prismRing, 2, 520, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega11_midnightvelvet_planetorbit", "Midnight Velvet Planet Orbit", .cosmic, .planetOrbit, 2, 545, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "circle.fill"),
        d("mega11_midnightvelvet_phoenixring", "Midnight Velvet Phoenix Wreath", .arcane, .phoenixRing, 2, 570, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "flame.fill"),
        d("mega11_midnightvelvet_frostcrown", "Midnight Velvet Frost Crown", .frame, .frostCrown, 2, 595, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)], glyph: "snowflake"),
        d("mega11_midnightvelvet_eclipsevoid", "Midnight Velvet Eclipse Void", .cosmic, .eclipseVoid, 2, 620, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega11_midnightvelvet_aurorahalo", "Midnight Velvet Aurora Halo", .aura, .auroraHalo, 2, 645, [Color(red: 0.50, green: 0.40, blue: 0.95), Color(red: 0.25, green: 0.20, blue: 0.60)]),
        d("mega11_plasmaheart_prismring", "Plasma Heart Prism Ring", .frame, .prismRing, 2, 520, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega11_plasmaheart_planetorbit", "Plasma Heart Planet Orbit", .cosmic, .planetOrbit, 2, 545, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "circle.fill"),
        d("mega11_plasmaheart_phoenixring", "Plasma Heart Phoenix Wreath", .arcane, .phoenixRing, 2, 570, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "flame.fill"),
        d("mega11_plasmaheart_frostcrown", "Plasma Heart Frost Crown", .frame, .frostCrown, 2, 595, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)], glyph: "snowflake"),
        d("mega11_plasmaheart_eclipsevoid", "Plasma Heart Eclipse Void", .cosmic, .eclipseVoid, 2, 620, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega11_plasmaheart_aurorahalo", "Plasma Heart Aurora Halo", .aura, .auroraHalo, 2, 645, [Color(red: 1.00, green: 0.45, blue: 0.70), Color(red: 0.85, green: 0.30, blue: 1.00)]),
        d("mega11_glacierking_prismring", "Glacier King Prism Ring", .frame, .prismRing, 2, 520, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega11_glacierking_planetorbit", "Glacier King Planet Orbit", .cosmic, .planetOrbit, 2, 545, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "circle.fill"),
        d("mega11_glacierking_phoenixring", "Glacier King Phoenix Wreath", .arcane, .phoenixRing, 2, 570, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "flame.fill"),
        d("mega11_glacierking_frostcrown", "Glacier King Frost Crown", .frame, .frostCrown, 2, 595, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)], glyph: "snowflake"),
        d("mega11_glacierking_eclipsevoid", "Glacier King Eclipse Void", .cosmic, .eclipseVoid, 2, 620, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega11_glacierking_aurorahalo", "Glacier King Aurora Halo", .aura, .auroraHalo, 2, 645, [Color(red: 0.60, green: 0.90, blue: 1.00), Color(red: 0.45, green: 0.70, blue: 1.00)]),
        d("mega11_phoenixash_prismring", "Phoenix Ash Prism Ring", .frame, .prismRing, 2, 520, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega11_phoenixash_planetorbit", "Phoenix Ash Planet Orbit", .cosmic, .planetOrbit, 2, 545, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "circle.fill"),
        d("mega11_phoenixash_phoenixring", "Phoenix Ash Phoenix Wreath", .arcane, .phoenixRing, 2, 570, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "flame.fill"),
        d("mega11_phoenixash_frostcrown", "Phoenix Ash Frost Crown", .frame, .frostCrown, 2, 595, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)], glyph: "snowflake"),
        d("mega11_phoenixash_eclipsevoid", "Phoenix Ash Eclipse Void", .cosmic, .eclipseVoid, 2, 620, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega11_phoenixash_aurorahalo", "Phoenix Ash Aurora Halo", .aura, .auroraHalo, 2, 645, [Color(red: 1.00, green: 0.55, blue: 0.30), Color(red: 0.90, green: 0.25, blue: 0.35)]),
        d("mega11_eclipsecrown_prismring", "Eclipse Crown Prism Ring", .frame, .prismRing, 3, 880, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega11_eclipsecrown_planetorbit", "Eclipse Crown Planet Orbit", .cosmic, .planetOrbit, 3, 940, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "circle.fill"),
        d("mega11_eclipsecrown_phoenixring", "Eclipse Crown Phoenix Wreath", .arcane, .phoenixRing, 3, 1000, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "flame.fill"),
        d("mega11_eclipsecrown_frostcrown", "Eclipse Crown Frost Crown", .frame, .frostCrown, 3, 1060, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)], glyph: "snowflake"),
        d("mega11_eclipsecrown_eclipsevoid", "Eclipse Crown Eclipse Void", .cosmic, .eclipseVoid, 3, 1120, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega11_eclipsecrown_aurorahalo", "Eclipse Crown Aurora Halo", .aura, .auroraHalo, 3, 1180, [Color(red: 1.00, green: 0.78, blue: 0.30), Color(red: 0.95, green: 0.60, blue: 0.15)]),
        d("mega11_voidmonarch_prismring", "Void Monarch Prism Ring", .frame, .prismRing, 3, 880, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega11_voidmonarch_planetorbit", "Void Monarch Planet Orbit", .cosmic, .planetOrbit, 3, 940, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "circle.fill"),
        d("mega11_voidmonarch_phoenixring", "Void Monarch Phoenix Wreath", .arcane, .phoenixRing, 3, 1000, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "flame.fill"),
        d("mega11_voidmonarch_frostcrown", "Void Monarch Frost Crown", .frame, .frostCrown, 3, 1060, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)], glyph: "snowflake"),
        d("mega11_voidmonarch_eclipsevoid", "Void Monarch Eclipse Void", .cosmic, .eclipseVoid, 3, 1120, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega11_voidmonarch_aurorahalo", "Void Monarch Aurora Halo", .aura, .auroraHalo, 3, 1180, [Color(red: 0.75, green: 0.60, blue: 1.00), Color(red: 0.45, green: 0.35, blue: 0.90)]),
        d("mega11_starforge_prismring", "Starforge Prism Ring", .frame, .prismRing, 3, 880, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega11_starforge_planetorbit", "Starforge Planet Orbit", .cosmic, .planetOrbit, 3, 940, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "circle.fill"),
        d("mega11_starforge_phoenixring", "Starforge Phoenix Wreath", .arcane, .phoenixRing, 3, 1000, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "flame.fill"),
        d("mega11_starforge_frostcrown", "Starforge Frost Crown", .frame, .frostCrown, 3, 1060, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)], glyph: "snowflake"),
        d("mega11_starforge_eclipsevoid", "Starforge Eclipse Void", .cosmic, .eclipseVoid, 3, 1120, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega11_starforge_aurorahalo", "Starforge Aurora Halo", .aura, .auroraHalo, 3, 1180, [Color(red: 1.00, green: 0.85, blue: 0.45), Color(red: 1.00, green: 0.65, blue: 0.85)]),
        d("mega11_omegadawn_prismring", "Omega Dawn Prism Ring", .frame, .prismRing, 3, 880, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("mega11_omegadawn_planetorbit", "Omega Dawn Planet Orbit", .cosmic, .planetOrbit, 3, 940, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "circle.fill"),
        d("mega11_omegadawn_phoenixring", "Omega Dawn Phoenix Wreath", .arcane, .phoenixRing, 3, 1000, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "flame.fill"),
        d("mega11_omegadawn_frostcrown", "Omega Dawn Frost Crown", .frame, .frostCrown, 3, 1060, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)], glyph: "snowflake"),
        d("mega11_omegadawn_eclipsevoid", "Omega Dawn Eclipse Void", .cosmic, .eclipseVoid, 3, 1120, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
        d("mega11_omegadawn_aurorahalo", "Omega Dawn Aurora Halo", .aura, .auroraHalo, 3, 1180, [Color(red: 1.00, green: 0.70, blue: 0.50), Color(red: 0.85, green: 0.40, blue: 0.75)]),
    ]

    private static func d(_ id: String, _ name: String, _ category: DecorationCategory,
                          _ style: DecorationStyle, _ rarity: Int, _ price: Int,
                          _ colors: [Color], glyph: String? = nil) -> CortexDecoration {
        CortexDecoration(id: id, name: name, category: category, style: style,
                         rarity: rarity, price: price, colors: colors, glyph: glyph)
    }

    /// 7.0: a decoration belongs to one of two layers. Frames sit on the avatar's edge, every
    /// other set floats around it — so a frame and an aura can be worn at the same time.
    var slot: DecorationSlot { category == .frame ? .frame : .aura }

    /// Resolves a stored value that may hold one decoration ("frame_galaxy") or a stack
    /// ("frame_galaxy|glow_fireflies"). Unknown ids are approximated, never dropped.
    static func list(_ raw: String) -> [CortexDecoration] {
        raw.split(separator: "|")
            .compactMap { named(String($0).trimmingCharacters(in: .whitespaces)) }
    }

    /// The value to store for a two-layer combination.
    static func encode(frame: String?, aura: String?) -> String {
        [frame, aura].compactMap { value in
            guard let value, !value.isEmpty, value != "none" else { return nil }
            return value
        }.joined(separator: "|")
    }

    static func matching(_ category: DecorationCategory?) -> [CortexDecoration] {
        guard let category else { return all }
        return all.filter { $0.category == category }
    }

    /// Resolves a stored id — including ids from the old catalogue — to a decoration that can
    /// actually be drawn. Never returns nil for a non-“none” id: an unknown one is approximated,
    /// so an old profile keeps a visible, animated decoration instead of an empty circle.
    static func named(_ id: String) -> CortexDecoration? {
        if id == "none" || id.isEmpty { return nil }
        if let exact = all.first(where: { $0.id == id }) { return exact }
        let lower = id.lowercased()
        let tint: [Color]
        if lower.contains("gold") || lower.contains("royal") || lower.contains("legend") || lower.contains("divine") { tint = [.yellow, .white] }
        else if lower.contains("cyan") || lower.contains("ocean") || lower.contains("ice") { tint = [.cyan, .blue] }
        else if lower.contains("pink") || lower.contains("sakura") || lower.contains("heart") { tint = [.pink, Color(red: 1, green: 0.8, blue: 0.9)] }
        else if lower.contains("fire") || lower.contains("ember") || lower.contains("flame") { tint = [.orange, .yellow] }
        else if lower.contains("green") || lower.contains("aurora") || lower.contains("mint") { tint = [.mint, .teal] }
        else if lower.contains("halloween") || lower.contains("pumpkin") || lower.contains("spooky") { tint = [.orange, Color(red: 0.8, green: 0.3, blue: 0.05)] }
        else { tint = [Color.cortexPurple, .pink] }
        let isFrame = lower.hasPrefix("frame") || lower.contains("ring") || lower.contains("border")
        return CortexDecoration(id: id, name: id.replacingOccurrences(of: "_", with: " ").capitalized,
                                category: isFrame ? .frame : .aura,
                                style: isFrame ? .ring : .auraGlow,
                                rarity: 1, price: 0, colors: tint)
    }
}

// MARK: - The drawing

/// Draws one decoration around (and behind) the avatar. `size` is the avatar's side length;
/// the art extends about 25 % beyond it, so the caller should leave room.
struct DecorationArt: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let decoration: CortexDecoration
    let size: CGFloat
    /// Grids of 40 previews run with this off: they show the artwork in a fixed pose instead of
    /// starting forty animation clocks at once.
    var animated = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ObservedObject private var motionSettings = MotionSettings.shared

    private var still: Bool { !animated || reduceMotion || !motionSettings.cardTilt }

    var body: some View {
        TimelineView(.animation(minimumInterval: still ? 1 : 1.0 / 12.0, paused: still)) { timeline in
            let t = still ? 12.0 : timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                switch decoration.style {
                case .ring: ring(t, thick: true)
                case .doubleRing: doubleRing(t)
                case .ticks: ticks(t)
                case .hex: hexagon(t)
                case .starPoints: starPoints(t)
                case .neonDash: neonDash(t)
                case .auraGlow: auraGlow(t)
                case .auraRays: auraRays(t)
                case .auraRibbons: auraRibbons(t)
                case .orbit: orbit(t, rising: false)
                case .twinkle: twinkle(t)
                case .rise: orbit(t, rising: true)
                case .fall: fall(t)
                case .glyphOrbit: glyphOrbit(t)
                case .plasma: plasma(t)
                case .halo: halo(t)
                case .crystal: crystal(t)
                case .confetti: confetti(t)
                case .waves: waves(t)
                case .bolt: bolt(t)
                default: MegaDecorationArt(decoration: decoration, size: size, t: t)
                }
            }
            .frame(width: size, height: size)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // ---- helpers ----

    private func random(_ i: Int, _ salt: Int) -> Double {
        let v = sin(Double(i) * 127.1 + Double(salt) * 311.7) * 43758.5453
        return v - floor(v)
    }

    private var radius: CGFloat { size * 0.5 }

    private func angular(_ colors: [Color]) -> AngularGradient {
        AngularGradient(colors: colors + [colors[0]], center: .center)
    }

    // ---- frames ----

    private func ring(_ t: Double, thick: Bool) -> some View {
        ZStack {
            Circle()
                .strokeBorder(angular([decoration.primary, decoration.secondary, decoration.primary]),
                              lineWidth: max(5, size * 0.075))
                .rotationEffect(.degrees(t * 14))
            Circle()
                .stroke(decoration.secondary.opacity(0.25), lineWidth: 1)
                .padding(size * 0.045)
            Circle()
                .stroke(decoration.primary.opacity(0.35), lineWidth: 1)
                .padding(-size * 0.035)
                .scaleEffect(1 + CGFloat(sin(t / 2.2)) * 0.02)
                .blur(radius: 2)
        }
        .shadow(color: decoration.primary.opacity(0.55), radius: size * 0.09)
    }

    private func doubleRing(_ t: Double) -> some View {
        ZStack {
            Circle().strokeBorder(angular([decoration.primary, decoration.secondary, decoration.primary]), lineWidth: max(4, size * 0.055))
                .rotationEffect(.degrees(t * 12))
            Circle().stroke(decoration.secondary.opacity(0.8), lineWidth: max(1.5, size * 0.014))
                .padding(-size * 0.06)
                .rotationEffect(.degrees(-t * 22))
            ForEach(0..<16, id: \.self) { i in
                Capsule().fill(decoration.primary.opacity(0.7))
                    .frame(width: max(1, size * 0.012), height: size * 0.05)
                    .offset(y: -radius - size * 0.06)
                    .rotationEffect(.degrees(Double(i) / 16 * 360 + t * 22))
            }
        }
        .shadow(color: decoration.primary.opacity(0.5), radius: size * 0.08)
    }

    private func ticks(_ t: Double) -> some View {
        ZStack {
            Circle().strokeBorder(angular([decoration.primary, decoration.secondary, decoration.primary]), lineWidth: max(4, size * 0.05))
            ForEach(0..<24, id: \.self) { i in
                let big = i % 6 == 0
                Capsule()
                    .fill(big ? decoration.secondary : decoration.primary.opacity(0.75))
                    .frame(width: max(1, size * (big ? 0.02 : 0.012)), height: size * (big ? 0.09 : 0.05))
                    .offset(y: -radius - size * 0.02)
                    .rotationEffect(.degrees(Double(i) / 24 * 360 + t * 8))
            }
        }
        .shadow(color: decoration.primary.opacity(0.6), radius: size * 0.08)
    }

    private func hexagon(_ t: Double) -> some View {
        ZStack {
            PolygonShape(sides: 6)
                .stroke(angular([decoration.primary, decoration.secondary, decoration.primary]), lineWidth: max(3, size * 0.045))
                .frame(width: size * 1.02, height: size * 1.02)
                .rotationEffect(.degrees(t * 10))
            PolygonShape(sides: 6)
                .stroke(decoration.secondary.opacity(0.45), lineWidth: 1)
                .frame(width: size * 1.18, height: size * 1.18)
                .rotationEffect(.degrees(-t * 14))
        }
        .shadow(color: decoration.primary.opacity(0.5), radius: size * 0.08)
    }

    private func starPoints(_ t: Double) -> some View {
        ZStack {
            Circle().stroke(decoration.primary.opacity(0.5), lineWidth: max(2, size * 0.02))
            StarShape(points: 8).stroke(angular([decoration.primary, decoration.secondary]), lineWidth: max(2.5, size * 0.03))
                .frame(width: size * 1.16, height: size * 1.16)
                .rotationEffect(.degrees(t * 6))
                .shadow(color: decoration.primary.opacity(0.7), radius: size * 0.06)
        }
    }

    private func neonDash(_ t: Double) -> some View {
        ZStack {
            Circle()
                .strokeBorder(style: StrokeStyle(lineWidth: max(4, size * 0.05), dash: [size * 0.12, size * 0.06]))
                .foregroundStyle(decoration.primary)
                .rotationEffect(.degrees(t * 26))
                .shadow(color: decoration.primary.opacity(0.9), radius: size * 0.07)
            Circle()
                .strokeBorder(style: StrokeStyle(lineWidth: max(2, size * 0.02), dash: [size * 0.04, size * 0.05]))
                .foregroundStyle(decoration.secondary.opacity(0.8))
                .padding(-size * 0.05)
                .rotationEffect(.degrees(-t * 18))
        }
    }

    // ---- auras ----

    private func auraGlow(_ t: Double) -> some View {
        let pulse = 1 + CGFloat(sin(t / 1.9)) * 0.06
        return ZStack {
            Circle()
                .fill(RadialGradient(colors: [decoration.primary.opacity(0.55), decoration.secondary.opacity(0.18), .clear],
                                     center: .center, startRadius: size * 0.28, endRadius: size * 0.72))
                .scaleEffect(pulse)
            Circle().stroke(decoration.primary.opacity(0.7), lineWidth: max(2, size * 0.02))
                .blur(radius: size * 0.02)
                .scaleEffect(pulse)
        }
    }

    private func auraRays(_ t: Double) -> some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [decoration.primary.opacity(0.35), .clear], center: .center,
                                     startRadius: size * 0.3, endRadius: size * 0.7))
            ForEach(0..<12, id: \.self) { i in
                Capsule()
                    .fill(LinearGradient(colors: [decoration.primary.opacity(0.85), .clear], startPoint: .bottom, endPoint: .top))
                    .frame(width: max(1.5, size * 0.02), height: size * (0.22 + 0.08 * CGFloat(random(i, 3))))
                    .offset(y: -radius - size * 0.16)
                    .rotationEffect(.degrees(Double(i) / 12 * 360 + t * 12))
            }
        }
    }

    private func auraRibbons(_ t: Double) -> some View {
        ZStack {
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .trim(from: CGFloat(random(i, 1) * 0.4), to: CGFloat(random(i, 1) * 0.4 + 0.45))
                    .stroke(LinearGradient(colors: [decoration.primary.opacity(0.85), decoration.secondary.opacity(0.35)],
                                           startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: max(2, size * 0.035), lineCap: .round))
                    .padding(-size * CGFloat(0.02 + Double(i) * 0.045))
                    .rotationEffect(.degrees(t * (10 + Double(i) * 7)))
                    .blur(radius: i == 2 ? size * 0.02 : 0)
            }
        }
    }

    // ---- particles ----

    private func orbit(_ t: Double, rising: Bool) -> some View {
        ZStack {
            if rising {
                Circle().fill(RadialGradient(colors: [decoration.primary.opacity(0.3), .clear], center: .center,
                                             startRadius: size * 0.25, endRadius: size * 0.7))
            }
            ForEach(0..<12, id: \.self) { i in
                let base = random(i, 1) * 2 * Double.pi
                let speed = 0.30 + random(i, 2) * 0.55
                let bob = sin(t * 0.8 + Double(i)) * 0.05
                let r = size * (0.50 + CGFloat(random(i, 4)) * 0.14 + CGFloat(bob))
                let angle = base + t * speed
                let dot = max(3, size * CGFloat(0.035 + random(i, 5) * 0.05))
                let fade = rising ? (0.35 + 0.65 * abs(sin(t * 0.6 + Double(i)))) : 1.0
                Group {
                    if let glyph = decoration.glyph {
                        Image(systemName: glyph)
                            .font(.system(size: dot * 1.3, weight: .bold))
                            .foregroundStyle(decoration.primary.opacity(fade))
                    } else {
                        Circle().fill(decoration.primary.opacity(fade))
                            .frame(width: dot, height: dot)
                            .shadow(color: decoration.primary.opacity(0.9), radius: dot * 0.8)
                    }
                }
                .offset(x: CGFloat(cos(angle)) * r, y: CGFloat(sin(angle)) * r)
            }
        }
    }

    private func twinkle(_ t: Double) -> some View {
        ZStack {
            Circle().stroke(decoration.primary.opacity(0.35), lineWidth: max(1.5, size * 0.015))
            ForEach(0..<10, id: \.self) { i in
                let angle = random(i, 1) * 2 * Double.pi
                let r = size * (0.52 + CGFloat(random(i, 2)) * 0.16)
                let tw = 0.25 + 0.75 * pow(abs(sin(t * (0.7 + random(i, 3)) + Double(i))), 2)
                let dot = max(2, size * CGFloat(0.02 + random(i, 4) * 0.03))
                Group {
                    if let glyph = decoration.glyph {
                        Image(systemName: glyph)
                            .font(.system(size: dot * 1.5, weight: .bold))
                            .foregroundStyle(decoration.primary.opacity(tw))
                    } else {
                        Circle().fill(decoration.secondary.opacity(tw))
                            .frame(width: dot, height: dot)
                    }
                }
                .offset(x: CGFloat(cos(angle)) * r, y: CGFloat(sin(angle)) * r)
                .shadow(color: decoration.primary.opacity(tw * 0.9), radius: dot)
            }
        }
    }

    private func fall(_ t: Double) -> some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [decoration.primary.opacity(0.16), .clear], center: .center,
                                     startRadius: size * 0.3, endRadius: size * 0.68))
            ForEach(0..<10, id: \.self) { i in
                let speed = 0.18 + random(i, 1) * 0.22
                let x = (random(i, 2) - 0.5) * Double(size) * 1.5
                let startY = random(i, 3) * Double(size)
                let span = Double(size) * 1.3
                let y = ((startY + t * speed * 60).truncatingRemainder(dividingBy: span)) - Double(size) * 0.65
                let drift = sin(t * 0.9 + Double(i)) * Double(size) * 0.05
                let dot = max(3, size * CGFloat(0.03 + random(i, 4) * 0.04))
                Group {
                    if let glyph = decoration.glyph {
                        Image(systemName: glyph)
                            .font(.system(size: dot * 1.25, weight: .semibold))
                            .foregroundStyle(decoration.primary.opacity(0.9))
                            .rotationEffect(.degrees(sin(t + Double(i)) * 25))
                    } else {
                        Circle().fill(decoration.primary.opacity(0.9)).frame(width: dot, height: dot)
                    }
                }
                .offset(x: CGFloat(x + drift), y: CGFloat(y))
            }
        }
    }

    // ---- 7.0 styles ----

    /// A liquid, uneven ring: many short arcs at slightly different radii, so the edge reads
    /// as plasma instead of a stroke.
    private func plasma(_ t: Double) -> some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [.clear, decoration.primary.opacity(0.28), .clear],
                                     center: .center, startRadius: size * 0.30, endRadius: size * 0.55))
            ForEach(0..<36, id: \.self) { i in
                let wobble = 0.5 + 0.5 * sin(t * 1.6 + Double(i) * 0.55)
                Capsule()
                    .fill(i % 3 == 0 ? decoration.secondary : decoration.primary)
                    .frame(width: max(1.5, size * 0.018), height: size * (0.03 + 0.05 * CGFloat(wobble)))
                    .offset(y: -radius - size * CGFloat(0.005 + 0.02 * wobble))
                    .rotationEffect(.degrees(Double(i) / 36 * 360 + t * 20))
                    .opacity(0.5 + 0.5 * wobble)
            }
            Circle()
                .strokeBorder(angular([decoration.primary.opacity(0.9), .clear, decoration.secondary.opacity(0.8), .clear]),
                              lineWidth: max(3, size * 0.04))
                .rotationEffect(.degrees(t * 32))
                .blur(radius: size * 0.01)
        }
        .shadow(color: decoration.primary.opacity(0.7), radius: size * 0.10)
    }

    /// A thin, bright disc floating above the avatar, with a soft light cone under it.
    private func halo(_ t: Double) -> some View {
        let tilt = 18.0 + sin(t / 3.0) * 3.0
        return ZStack {
            Capsule()
                .fill(LinearGradient(colors: [.clear, decoration.primary.opacity(0.35), .clear],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size * 0.55, height: size * 0.5)
                .offset(y: -size * 0.28)
                .blur(radius: size * 0.06)
            Ellipse()
                .strokeBorder(decoration.primary, lineWidth: max(3, size * 0.035))
                .frame(width: size * 0.56, height: size * 0.16)
                .offset(y: -size * 0.40)
                .rotation3DEffect(.degrees(tilt), axis: (x: 1, y: 0, z: 0))
                .shadow(color: decoration.primary.opacity(0.9), radius: size * 0.05)
            Ellipse()
                .strokeBorder(decoration.secondary.opacity(0.55), lineWidth: 1)
                .frame(width: size * 0.70, height: size * 0.20)
                .offset(y: -size * 0.40)
                .rotation3DEffect(.degrees(tilt), axis: (x: 1, y: 0, z: 0))
        }
    }

    /// Sixteen hard facets, each a triangle from the centre to the rim, with a bright outline.
    private func crystal(_ t: Double) -> some View {
        ZStack {
            ForEach(0..<16, id: \.self) { i in
                TriangleFacet()
                    .fill(LinearGradient(colors: [decoration.primary.opacity(i % 2 == 0 ? 0.55 : 0.22),
                                                  decoration.secondary.opacity(0.10)],
                                         startPoint: .top, endPoint: .bottom))
                    .rotationEffect(.degrees(Double(i) / 16 * 360 + t * 6))
                    .frame(width: size * 1.02, height: size * 1.02)
            }
            Circle()
                .strokeBorder(angular([decoration.primary, .white.opacity(0.9), decoration.secondary, decoration.primary]),
                              lineWidth: max(2.5, size * 0.028))
                .rotationEffect(.degrees(-t * 12))
        }
        .shadow(color: decoration.primary.opacity(0.55), radius: size * 0.08)
    }

    /// Coloured paper pieces spinning outward from the rim.
    private func confetti(_ t: Double) -> some View {
        ZStack {
            ForEach(0..<22, id: \.self) { i in
                confettiPiece(index: i, time: t)
            }
        }
    }

    // Explicit intermediate types keep the iOS 26 SwiftUI type checker bounded.
    private func confettiPiece(index i: Int, time t: Double) -> some View {
        let angle: Double = random(i, 1) * 2.0 * Double.pi
        let speed: Double = 0.12 + random(i, 2) * 0.10
        let outward: Double = (t * speed + random(i, 3)).truncatingRemainder(dividingBy: 1.0)
        let radius: CGFloat = size * (0.40 + CGFloat(outward) * 0.30)
        let colors: [Color] = [decoration.primary, decoration.secondary, decoration.primary.opacity(0.65)]
        let color: Color = colors[i % colors.count]
        let width: CGFloat = size * CGFloat(0.020 + random(i, 4) * 0.02)
        let height: CGFloat = size * CGFloat(0.012 + random(i, 5) * 0.018)
        let rotation: Angle = .degrees(t * 120.0 + Double(i) * 37.0)
        let offsetX: CGFloat = CGFloat(cos(angle)) * radius
        let offsetY: CGFloat = CGFloat(sin(angle)) * radius
        let alpha: Double = 1.0 - outward * 0.85
        return RoundedRectangle(cornerRadius: 1.2)
            .fill(color)
            .frame(width: width, height: height)
            .rotationEffect(rotation)
            .offset(x: offsetX, y: offsetY)
            .opacity(alpha)
    }

    /// Two ribbons of light sliding around the rim, out of phase.
    private func waves(_ t: Double) -> some View {
        ZStack {
            ForEach(0..<2, id: \.self) { layer in
                Circle()
                    .trim(from: CGFloat((t * 0.10 + Double(layer) * 0.5).truncatingRemainder(dividingBy: 1)),
                          to: CGFloat((t * 0.10 + Double(layer) * 0.5).truncatingRemainder(dividingBy: 1)) + 0.55)
                    .stroke(LinearGradient(colors: [decoration.primary, decoration.secondary.opacity(0.2)],
                                           startPoint: .leading, endPoint: .trailing),
                            style: StrokeStyle(lineWidth: max(3, size * (0.05 - CGFloat(layer) * 0.015)), lineCap: .round))
                    .padding(-size * CGFloat(0.01 + Double(layer) * 0.04))
                    .rotationEffect(.degrees(t * 8 * (layer == 0 ? 1 : -0.7)))
                    .blur(radius: layer == 0 ? 0 : size * 0.02)
            }
            Circle()
                .stroke(decoration.primary.opacity(0.20), lineWidth: max(1, size * 0.012))
                .padding(-size * 0.075)
                .scaleEffect(1 + CGFloat(sin(t * 1.4)) * 0.015)
        }
        .shadow(color: decoration.primary.opacity(0.5), radius: size * 0.06)
    }

    /// Four short electric arcs that jump around the rim at irregular intervals.
    private func bolt(_ t: Double) -> some View {
        ZStack {
            Circle().stroke(decoration.secondary.opacity(0.30), lineWidth: max(1.5, size * 0.015))
            ForEach(0..<4, id: \.self) { i in
                let step = floor(t * 1.4 + Double(i) * 0.7)
                let jitter = random(i, Int(step)) * 40 - 20
                let start = Double(i) * 90 + jitter + t * 12
                Image(systemName: "bolt.fill")
                    .font(.system(size: max(8, size * 0.11), weight: .black))
                    .foregroundStyle(decoration.primary)
                    .shadow(color: decoration.secondary.opacity(0.9), radius: size * 0.03)
                    .rotationEffect(.degrees(90))
                    .offset(y: -radius - size * 0.02)
                    .rotationEffect(.degrees(start))
                    .opacity(0.55 + 0.45 * (0.5 + 0.5 * sin(t * 9 + Double(i))))
            }
        }
    }

    private func glyphOrbit(_ t: Double) -> some View {
        ZStack {
            Circle()
                .strokeBorder(style: StrokeStyle(lineWidth: max(1.5, size * 0.012), dash: [2, size * 0.05]))
                .foregroundStyle(decoration.primary.opacity(0.55))
                .padding(-size * 0.02)
                .rotationEffect(.degrees(t * 8))
            ForEach(0..<8, id: \.self) { i in
                let angle = Double(i) / 8 * 2 * Double.pi + t * 0.35
                let r = size * (0.56 + CGFloat(sin(t * 0.7 + Double(i)) * 0.03))
                Image(systemName: decoration.glyph ?? "sparkle")
                    .font(.system(size: max(6, size * 0.075), weight: .bold))
                    .foregroundStyle(decoration.primary.opacity(0.95))
                    .rotationEffect(.degrees(t * 30 + Double(i) * 45))
                    .shadow(color: decoration.secondary.opacity(0.8), radius: size * 0.02)
                    .offset(x: CGFloat(cos(angle)) * r, y: CGFloat(sin(angle)) * r)
            }
        }
    }
}

/// A regular polygon, used by the hex frame.
struct PolygonShape: Shape {
    let sides: Int
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        for i in 0..<sides {
            let angle = -Double.pi / 2 + Double(i) / Double(sides) * 2 * Double.pi
            let point = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

/// A star outline with pointed rays, used by the galaxy frame.
struct StarShape: Shape {
    let points: Int
    var innerRatio: CGFloat = 0.72
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        for i in 0..<(points * 2) {
            let ratio = i % 2 == 0 ? outer : outer * innerRatio
            let angle = -Double.pi / 2 + Double(i) / Double(points * 2) * 2 * Double.pi
            let point = CGPoint(x: center.x + CGFloat(cos(angle)) * ratio, y: center.y + CGFloat(sin(angle)) * ratio)
            if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - The avatar itself

/// The avatar plus its decoration. Same API as before, so every call site keeps working.
struct NativeAvatar: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    let raw: String?
    var decoration = "none"
    var animated = true
    var dcDecoration: String? = nil

    // 12.0.3 PERF: a base64-avatar dekódolása egyszer történik (korábban
    // minden render újradekódolta a teljes adatot).
    @State private var decodedImage: UIImage?

    private static func decodeDataImage(_ raw: String?) -> UIImage? {
        guard let raw, raw.hasPrefix("data:image/"), let comma = raw.firstIndex(of: ","), let data = Data(base64Encoded: String(raw[raw.index(after: comma)...])), data.count <= 600_000 else { return nil }
        return UIImage(data: data)
    }

    @ViewBuilder private var avatarImage: some View {
        if let decodedImage { Image(uiImage: decodedImage).resizable().scaledToFill() }
        else if let url = Anime.imageURL(raw) {
            if url.pathExtension.lowercased() == "gif" { AnimatedRemoteImage(url: url) }
            else { AnimeArtwork(url: url) }
        }
        else {
            Color.cortexPanel.overlay {
                Image(systemName: "person.fill").font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(Color.cortexPurple.opacity(0.85))
            }
        }
    }

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let layers = CortexDecoration.list(decoration)
                .sorted { ($0.slot == .frame ? 1 : 0) < ($1.slot == .frame ? 1 : 0) }
            ZStack {
                ForEach(layers) { layer in
                    DecorationArt(decoration: layer,
                                  size: side * (layer.slot == .frame ? 0.86 : 0.96),
                                  animated: animated)
                        .frame(width: side, height: side)
                }
                avatarImage
                    .frame(width: side * 0.80, height: side * 0.80)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(.white.opacity(0.10), lineWidth: 1))
                if let dcDecoration, let dcURL = Anime.imageURL(dcDecoration) {
                    AsyncImage(url: dcURL) { phase in
                        if let dcImage = phase.image { dcImage.resizable().scaledToFit() }
                        else { EmptyView() }
                    }
                    .frame(width: side * 1.18, height: side * 1.18)
                    .allowsHitTesting(false)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .task(id: raw) { decodedImage = Self.decodeDataImage(raw) }
        .accessibilityHidden(true)
    }
}

/// One facet of the crystal decoration: a thin wedge from the centre to the rim.
struct TriangleFacet: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        let a1 = -Double.pi / 2 - 0.10
        let a2 = -Double.pi / 2 + 0.10
        path.move(to: center)
        path.addLine(to: CGPoint(x: center.x + CGFloat(cos(a1)) * r, y: center.y + CGFloat(sin(a1)) * r))
        path.addLine(to: CGPoint(x: center.x + CGFloat(cos(a2)) * r, y: center.y + CGFloat(sin(a2)) * r))
        path.closeSubpath()
        return path
    }
}
