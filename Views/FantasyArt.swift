import SwiftUI

// MARK: - Atmospheric Parallax Region Backdrops (8 Distinct Realms)
public struct RegionBackdropView: View {
    public let region: Region
    public var bossActive: Bool = false

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, sz in
                let w = sz.width, h = sz.height
                let palette = Self.colors(for: region, boss: bossActive)

                // Sky gradient
                let sky = Path(CGRect(origin: .zero, size: sz))
                ctx.fill(sky, with: .linearGradient(
                    Gradient(colors: [palette.skyTop, palette.skyMid, palette.skyLow]),
                    startPoint: CGPoint(x: w * 0.5, y: 0),
                    endPoint: CGPoint(x: w * 0.5, y: h * 0.78)
                ))

                // Celestial body (Sun / Moon / Rift)
                let sunCenter = CGPoint(x: w * 0.72, y: max(h * 0.24, min(h * 0.32, 158)))
                let haloR = min(w, h) * 0.34
                ctx.fill(
                    Path(ellipseIn: CGRect(x: sunCenter.x - haloR, y: sunCenter.y - haloR, width: haloR * 2, height: haloR * 2)),
                    with: .radialGradient(
                        Gradient(colors: [palette.celestial.opacity(0.55), palette.celestial.opacity(0.12), .clear]),
                        center: sunCenter, startRadius: 4, endRadius: haloR
                    )
                )
                let orbR = min(w, h) * 0.11
                ctx.fill(
                    Path(ellipseIn: CGRect(x: sunCenter.x - orbR, y: sunCenter.y - orbR, width: orbR * 2, height: orbR * 2)),
                    with: .color(palette.celestial.opacity(0.88))
                )

                // Twinkling stars in upper sky
                for i in 0..<18 {
                    let sx = (sin(Double(i) * 73.1 + 1.2) * 0.5 + 0.5) * w
                    let sy = (cos(Double(i) * 41.7 + 0.4) * 0.5 + 0.5) * h * 0.38
                    let twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * 1.8 + Double(i) * 1.3))
                    let sr = (i % 3 == 0 ? 2.2 : 1.3)
                    ctx.fill(Path(ellipseIn: CGRect(x: sx, y: sy, width: sr, height: sr)), with: .color(Color.white.opacity(twinkle * 0.7)))
                }

                // Distant mountain range silhouette
                var farMtn = Path()
                farMtn.move(to: CGPoint(x: 0, y: h * 0.72))
                let peaks: [(CGFloat, CGFloat)] = [(0.12, 0.46), (0.28, 0.56), (0.45, 0.39), (0.64, 0.52), (0.82, 0.42), (1.0, 0.55)]
                for (px, py) in peaks {
                    farMtn.addLine(to: CGPoint(x: w * px, y: h * py))
                }
                farMtn.addLine(to: CGPoint(x: w, y: h * 0.78))
                farMtn.addLine(to: CGPoint(x: 0, y: h * 0.78))
                farMtn.closeSubpath()
                ctx.fill(farMtn, with: .color(palette.farRidge.opacity(0.75)))

                // Midground ridge / ruins
                var midMtn = Path()
                midMtn.move(to: CGPoint(x: 0, y: h * 0.76))
                let midPeaks: [(CGFloat, CGFloat)] = [(0.18, 0.59), (0.36, 0.66), (0.58, 0.54), (0.78, 0.63), (1.0, 0.57)]
                for (px, py) in midPeaks {
                    midMtn.addLine(to: CGPoint(x: w * px, y: h * py))
                }
                midMtn.addLine(to: CGPoint(x: w, y: h * 0.82))
                midMtn.addLine(to: CGPoint(x: 0, y: h * 0.82))
                midMtn.closeSubpath()
                ctx.fill(midMtn, with: .color(palette.midRidge.opacity(0.85)))

                // Ground plane
                let groundRect = CGRect(x: 0, y: h * 0.72, width: w, height: h * 0.28)
                ctx.fill(Path(groundRect), with: .linearGradient(
                    Gradient(colors: [palette.groundTop, palette.groundBot]),
                    startPoint: CGPoint(x: 0, y: h * 0.72),
                    endPoint: CGPoint(x: 0, y: h)
                ))

                // Horizon rim light
                var horizon = Path()
                horizon.move(to: CGPoint(x: 0, y: h * 0.72))
                horizon.addLine(to: CGPoint(x: w, y: h * 0.72))
                ctx.stroke(horizon, with: .color(palette.celestial.opacity(0.32)), lineWidth: 1.5)

                // Drifting ambient motes (embers / fireflies / snow / arcane dust)
                for i in 0..<14 {
                    let seed = Double(i) * 19.7
                    let px = ((seed * 37.0 + t * (10.0 + Double(i % 4) * 5.0)).truncatingRemainder(dividingBy: Double(w + 20))) - 10
                    let py = h * 0.15 + (sin(t * 0.9 + seed) * 0.5 + 0.5) * h * 0.65
                    let pr = CGFloat(2.0 + Double(i % 3))
                    ctx.fill(Path(ellipseIn: CGRect(x: px, y: py, width: pr, height: pr)), with: .color(palette.mote.opacity(0.55)))
                }

                // Boss crimson vignette
                if bossActive {
                    ctx.fill(sky, with: .radialGradient(
                        Gradient(colors: [.clear, Color(hex: 0x9E1030).opacity(0.36)]),
                        center: CGPoint(x: w * 0.5, y: h * 0.5),
                        startRadius: w * 0.25,
                        endRadius: w * 0.75
                    ))
                }
            }
        }
    }

    private struct RealmColors {
        let skyTop, skyMid, skyLow, celestial, farRidge, midRidge, groundTop, groundBot, mote: Color
    }

    private static func colors(for r: Region, boss: Bool) -> RealmColors {
        switch r {
        case .meadow:
            return RealmColors(skyTop: Color(hex: 0x1B2B5C), skyMid: Color(hex: 0x3A608A), skyLow: Color(hex: 0x7EB39E), celestial: Color(hex: 0xFFE596), farRidge: Color(hex: 0x24424E), midRidge: Color(hex: 0x1C3839), groundTop: Color(hex: 0x2F5E3F), groundBot: Color(hex: 0x1A3828), mote: Color(hex: 0xFFE88A))
        case .fen:
            return RealmColors(skyTop: Color(hex: 0x131F2C), skyMid: Color(hex: 0x23444D), skyLow: Color(hex: 0x45756B), celestial: Color(hex: 0x8EF7E0), farRidge: Color(hex: 0x193138), midRidge: Color(hex: 0x13262A), groundTop: Color(hex: 0x21403C), groundBot: Color(hex: 0x112423), mote: Color(hex: 0x62FFE0))
        case .dunes:
            return RealmColors(skyTop: Color(hex: 0x3D1E47), skyMid: Color(hex: 0xA84B43), skyLow: Color(hex: 0xE89D5C), celestial: Color(hex: 0xFFE08C), farRidge: Color(hex: 0x8C433B), midRidge: Color(hex: 0x6B302E), groundTop: Color(hex: 0xC9884B), groundBot: Color(hex: 0x7A4728), mote: Color(hex: 0xFFD88A))
        case .frost:
            return RealmColors(skyTop: Color(hex: 0x0E1B3B), skyMid: Color(hex: 0x24497A), skyLow: Color(hex: 0x7BB6D9), celestial: Color(hex: 0xE8F8FF), farRidge: Color(hex: 0x23466E), midRidge: Color(hex: 0x193556), groundTop: Color(hex: 0x6CA2C9), groundBot: Color(hex: 0x30557A), mote: Color(hex: 0xFFFFFF))
        case .caverns:
            return RealmColors(skyTop: Color(hex: 0x140B29), skyMid: Color(hex: 0x2F1A5C), skyLow: Color(hex: 0x5B3699), celestial: Color(hex: 0x9EF2FF), farRidge: Color(hex: 0x231347), midRidge: Color(hex: 0x180C33), groundTop: Color(hex: 0x34215E), groundBot: Color(hex: 0x1A1036), mote: Color(hex: 0x7AF0FF))
        case .cinder:
            return RealmColors(skyTop: Color(hex: 0x1D0A14), skyMid: Color(hex: 0x5C191F), skyLow: Color(hex: 0xC44926), celestial: Color(hex: 0xFFB04F), farRidge: Color(hex: 0x3D1218), midRidge: Color(hex: 0x290B10), groundTop: Color(hex: 0x4A211F), groundBot: Color(hex: 0x240E10), mote: Color(hex: 0xFF8C42))
        case .skyreef:
            return RealmColors(skyTop: Color(hex: 0x1A2566), skyMid: Color(hex: 0x4356B0), skyLow: Color(hex: 0x99B7F5), celestial: Color(hex: 0xFFF3B8), farRidge: Color(hex: 0x303F85), midRidge: Color(hex: 0x24316B), groundTop: Color(hex: 0x4E64A8), groundBot: Color(hex: 0x29386B), mote: Color(hex: 0xFFF0A6))
        case .gloam:
            return RealmColors(skyTop: Color(hex: 0x0B0617), skyMid: Color(hex: 0x2A124A), skyLow: Color(hex: 0x61217A), celestial: Color(hex: 0xFF7096), farRidge: Color(hex: 0x1E0D36), midRidge: Color(hex: 0x130824), groundTop: Color(hex: 0x2E184A), groundBot: Color(hex: 0x160A26), mote: Color(hex: 0xD68CFF))
        }
    }
}

// MARK: - Detailed Dark-Fantasy Hero Sprite (10 Distinct Heroes)
public struct HeroSpriteView: View {
    public let look: Int
    public var size: CGFloat = 54
    public var lunge: Bool = false

    private static let palettes: [(cloak: Color, armor: Color, accent: Color, skin: Color)] = [
        (Color(hex: 0x2B4D8C), Color(hex: 0xB8C6DB), Color(hex: 0xF5B942), Color(hex: 0xE8B896)), // 0 Brann Warden
        (Color(hex: 0x246B48), Color(hex: 0x3B8C5E), Color(hex: 0xD9A74A), Color(hex: 0xF0C4A0)), // 1 Lyra Ranger
        (Color(hex: 0x4B2B8C), Color(hex: 0x6F46BD), Color(hex: 0xFFD25A), Color(hex: 0xD9A47C)), // 2 Orrin Sunweaver
        (Color(hex: 0xC8A76E), Color(hex: 0xF5EFE0), Color(hex: 0xFFCE54), Color(hex: 0x8D5A3E)), // 3 Sefa Lightkeeper
        (Color(hex: 0x1C1733), Color(hex: 0x372D5E), Color(hex: 0x9B7BFF), Color(hex: 0xE2C1A8)), // 4 Vex Shade
        (Color(hex: 0x7A3D28), Color(hex: 0xA85838), Color(hex: 0x45E0CC), Color(hex: 0xE8B896)), // 5 Tamsin Alchemist
        (Color(hex: 0x4A4E5E), Color(hex: 0x8C6B43), Color(hex: 0xFF8C42), Color(hex: 0xB57A54)), // 6 Rook Clockwright
        (Color(hex: 0x225C49), Color(hex: 0x489E7A), Color(hex: 0xA8FF78), Color(hex: 0x9E6B47)), // 7 Ysolde Beastcaller
        (Color(hex: 0x1B2B5C), Color(hex: 0x3B5CA8), Color(hex: 0x5CE1FF), Color(hex: 0xC88E68)), // 8 Azhar Starblade
        (Color(hex: 0x8A3B5E), Color(hex: 0xD9822B), Color(hex: 0xFFE596), Color(hex: 0xD49D78)), // 9 Noor Dawnseer
    ]

    public var body: some View {
        Canvas { ctx, sz in
            let w = sz.width, h = sz.height
            let p = Self.palettes[abs(look) % Self.palettes.count]

            // Ground shadow
            ctx.fill(
                Path(ellipseIn: CGRect(x: w * 0.22, y: h * 0.84, width: w * 0.56, height: h * 0.12)),
                with: .color(Color.black.opacity(0.4))
            )

            // Flowing cloak behind
            var cloak = Path()
            cloak.move(to: CGPoint(x: w * 0.34, y: h * 0.44))
            cloak.addLine(to: CGPoint(x: w * 0.18, y: h * 0.82))
            cloak.addLine(to: CGPoint(x: w * 0.72, y: h * 0.82))
            cloak.addLine(to: CGPoint(x: w * 0.64, y: h * 0.44))
            cloak.closeSubpath()
            ctx.fill(cloak, with: .color(p.cloak))

            // Boots / legs
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.34, y: h * 0.72, width: w * 0.12, height: h * 0.16), cornerRadius: 3), with: .color(Color(hex: 0x1E1730)))
            ctx.fill(Path(roundedRect: CGRect(x: w * 0.52, y: h * 0.72, width: w * 0.12, height: h * 0.16), cornerRadius: 3), with: .color(Color(hex: 0x1E1730)))

            // Armored torso with bevel
            let torso = Path(roundedRect: CGRect(x: w * 0.30, y: h * 0.44, width: w * 0.38, height: h * 0.32), cornerRadius: w * 0.1)
            ctx.fill(torso, with: .linearGradient(
                Gradient(colors: [p.armor, p.cloak]),
                startPoint: CGPoint(x: w * 0.3, y: h * 0.44),
                endPoint: CGPoint(x: w * 0.68, y: h * 0.76)
            ))
            // Belt & trim
            ctx.fill(Path(CGRect(x: w * 0.30, y: h * 0.62, width: w * 0.38, height: h * 0.06)), with: .color(p.accent))

            // Head
            let headRect = CGRect(x: w * 0.32, y: h * 0.18, width: w * 0.34, height: w * 0.34)
            ctx.fill(Path(ellipseIn: headRect), with: .color(p.skin))

            // Eyes
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.44, y: h * 0.31, width: w * 0.055, height: w * 0.065)), with: .color(Color(hex: 0x120D21)))
            ctx.fill(Path(ellipseIn: CGRect(x: w * 0.55, y: h * 0.31, width: w * 0.055, height: w * 0.065)), with: .color(Color(hex: 0x120D21)))

            // Distinctive headgear & weapon per hero class
            switch look % 10 {
            case 0: // Brann: Knight helm + kite shield + sword
                let helm = Path(roundedRect: CGRect(x: w * 0.30, y: h * 0.13, width: w * 0.38, height: h * 0.16), cornerRadius: w * 0.14)
                ctx.fill(helm, with: .color(p.armor))
                ctx.fill(Path(CGRect(x: w * 0.46, y: h * 0.08, width: w * 0.06, height: h * 0.12)), with: .color(SolPalette.ember))
                // Sword
                var blade = Path()
                blade.move(to: CGPoint(x: w * 0.72, y: h * 0.56))
                blade.addLine(to: CGPoint(x: w * 0.90, y: h * 0.18))
                ctx.stroke(blade, with: .color(Color(hex: 0xE6F2FF)), style: StrokeStyle(lineWidth: max(2.2, w * 0.06), lineCap: .round))
                // Shield
                let shield = Path(ellipseIn: CGRect(x: w * 0.18, y: h * 0.48, width: w * 0.24, height: h * 0.24))
                ctx.fill(shield, with: .color(p.cloak))
                ctx.stroke(shield, with: .color(p.accent), lineWidth: max(1.5, w * 0.04))
            case 1: // Lyra: Hood + bow
                var hood = Path()
                hood.move(to: CGPoint(x: w * 0.26, y: h * 0.32))
                hood.addQuadCurve(to: CGPoint(x: w * 0.70, y: h * 0.28), control: CGPoint(x: w * 0.46, y: h * 0.06))
                hood.closeSubpath()
                ctx.fill(hood, with: .color(p.cloak))
                var bow = Path()
                bow.addArc(center: CGPoint(x: w * 0.68, y: h * 0.54), radius: w * 0.22, startAngle: .degrees(-75), endAngle: .degrees(75), clockwise: false)
                ctx.stroke(bow, with: .color(p.accent), style: StrokeStyle(lineWidth: max(2, w * 0.05), lineCap: .round))
            case 2: // Orrin: Wizard hat + glowing staff
                var hat = Path()
                hat.move(to: CGPoint(x: w * 0.22, y: h * 0.26))
                hat.addLine(to: CGPoint(x: w * 0.49, y: h * 0.02))
                hat.addLine(to: CGPoint(x: w * 0.76, y: h * 0.26))
                hat.closeSubpath()
                ctx.fill(hat, with: .color(p.cloak))
                var staff = Path()
                staff.move(to: CGPoint(x: w * 0.76, y: h * 0.84))
                staff.addLine(to: CGPoint(x: w * 0.76, y: h * 0.24))
                ctx.stroke(staff, with: .color(Color(hex: 0x8F5E2A)), lineWidth: max(2, w * 0.05))
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.68, y: h * 0.16, width: w * 0.16, height: w * 0.16)), with: .color(p.accent))
            case 3: // Sefa: Golden halo + lantern
                ctx.stroke(Path(ellipseIn: CGRect(x: w * 0.34, y: h * 0.07, width: w * 0.30, height: h * 0.08)), with: .color(p.accent), lineWidth: max(1.8, w * 0.045))
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.72, y: h * 0.48, width: w * 0.16, height: h * 0.20), cornerRadius: 4), with: .color(p.accent))
            case 4: // Vex: Shadow cowl + twin daggers
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.30, y: h * 0.15, width: w * 0.38, height: h * 0.14), cornerRadius: 6), with: .color(p.cloak))
                var d1 = Path(); d1.move(to: CGPoint(x: w * 0.70, y: h * 0.56)); d1.addLine(to: CGPoint(x: w * 0.90, y: h * 0.40))
                var d2 = Path(); d2.move(to: CGPoint(x: w * 0.28, y: h * 0.56)); d2.addLine(to: CGPoint(x: w * 0.10, y: h * 0.42))
                ctx.stroke(d1, with: .color(p.accent), style: StrokeStyle(lineWidth: max(2, w * 0.05), lineCap: .round))
                ctx.stroke(d2, with: .color(p.accent), style: StrokeStyle(lineWidth: max(2, w * 0.05), lineCap: .round))
            case 5: // Tamsin: Brass goggles + glowing alchemy flask
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.34, y: h * 0.17, width: w * 0.13, height: w * 0.11)), with: .color(p.accent))
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.50, y: h * 0.17, width: w * 0.13, height: w * 0.11)), with: .color(p.accent))
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.68, y: h * 0.50, width: w * 0.20, height: w * 0.20)), with: .color(SolPalette.teal))
            case 6: // Rook: Visor + runed warhammer
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.30, y: h * 0.15, width: w * 0.38, height: h * 0.13), cornerRadius: 4), with: .color(p.cloak))
                var handle = Path(); handle.move(to: CGPoint(x: w * 0.74, y: h * 0.78)); handle.addLine(to: CGPoint(x: w * 0.78, y: h * 0.26))
                ctx.stroke(handle, with: .color(Color(hex: 0x6B4A2E)), lineWidth: max(2, w * 0.05))
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.66, y: h * 0.18, width: w * 0.26, height: h * 0.14), cornerRadius: 3), with: .color(p.accent))
            case 7: // Ysolde: Stag antlers + verdant staff
                var a1 = Path(); a1.move(to: CGPoint(x: w * 0.38, y: h * 0.20)); a1.addLine(to: CGPoint(x: w * 0.26, y: h * 0.05))
                var a2 = Path(); a2.move(to: CGPoint(x: w * 0.60, y: h * 0.20)); a2.addLine(to: CGPoint(x: w * 0.72, y: h * 0.05))
                ctx.stroke(a1, with: .color(Color(hex: 0xD9C29C)), style: StrokeStyle(lineWidth: max(2, w * 0.045), lineCap: .round))
                ctx.stroke(a2, with: .color(Color(hex: 0xD9C29C)), style: StrokeStyle(lineWidth: max(2, w * 0.045), lineCap: .round))
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.72, y: h * 0.24, width: w * 0.14, height: w * 0.14)), with: .color(p.accent))
            case 8: // Azhar: Star crest + twin astral blades
                var b1 = Path(); b1.move(to: CGPoint(x: w * 0.68, y: h * 0.56)); b1.addLine(to: CGPoint(x: w * 0.94, y: h * 0.20))
                ctx.stroke(b1, with: .color(p.accent), style: StrokeStyle(lineWidth: max(2.4, w * 0.06), lineCap: .round))
                ctx.fill(Path(ellipseIn: CGRect(x: w * 0.44, y: h * 0.10, width: w * 0.10, height: w * 0.10)), with: .color(p.accent))
            default: // Noor: Radiant floating solar orb
                let orbRect = CGRect(x: w * 0.66, y: h * 0.14, width: w * 0.24, height: w * 0.24)
                ctx.fill(Path(ellipseIn: orbRect), with: .radialGradient(
                    Gradient(colors: [Color.white, SolPalette.gold, SolPalette.ember]),
                    center: CGPoint(x: orbRect.midX, y: orbRect.midY), startRadius: 1, endRadius: w * 0.13
                ))
            }
        }
        .frame(width: size, height: size)
        .offset(x: lunge ? 6 : 0)
        .animation(.spring(response: 0.18, dampingFraction: 0.55), value: lunge)
    }
}

// MARK: - Detailed Dark-Fantasy Monster Sprite (8 Creatures + Boss Crown)
public struct MonsterSpriteView: View {
    public let type: MonsterType
    public let isBoss: Bool
    public let hitFlash: Bool
    public var size: CGFloat = 108

    public var body: some View {
        Canvas { ctx, sz in
            let w = sz.width, h = sz.height
            let cx = w * 0.5, cy = h * 0.56

            // Shadow
            ctx.fill(
                Path(ellipseIn: CGRect(x: w * 0.18, y: h * 0.84, width: w * 0.64, height: h * 0.12)),
                with: .color(Color.black.opacity(0.45))
            )

            // Boss aura
            if isBoss {
                ctx.fill(
                    Path(ellipseIn: CGRect(x: w * 0.06, y: h * 0.12, width: w * 0.88, height: h * 0.78)),
                    with: .radialGradient(
                        Gradient(colors: [SolPalette.ember.opacity(0.42), .clear]),
                        center: CGPoint(x: cx, y: cy), startRadius: 8, endRadius: w * 0.46
                    )
                )
            }

            let primary: Color
            let secondary: Color
            let eyeColor: Color
            switch type {
            case .slime: primary = Color(hex: 0x45D68A); secondary = Color(hex: 0x1B7A4B); eyeColor = Color(hex: 0xFFF3A1)
            case .bat: primary = Color(hex: 0x6F48A8); secondary = Color(hex: 0x351B5E); eyeColor = Color(hex: 0xFF5470)
            case .wolf: primary = Color(hex: 0x687A99); secondary = Color(hex: 0x2F3B52); eyeColor = Color(hex: 0xFFAA3B)
            case .golem: primary = Color(hex: 0x997B66); secondary = Color(hex: 0x4E392E); eyeColor = Color(hex: 0xFF6B3D)
            case .wisp: primary = Color(hex: 0x45E0CC); secondary = Color(hex: 0x1B6380); eyeColor = Color.white
            case .beetle: primary = Color(hex: 0xC47A2C); secondary = Color(hex: 0x5C3012); eyeColor = Color(hex: 0x8AFF6B)
            case .shroom: primary = Color(hex: 0xD94B6A); secondary = Color(hex: 0x7A1E3B); eyeColor = Color(hex: 0xFFE596)
            case .specter: primary = Color(hex: 0x9B6BFF); secondary = Color(hex: 0x2C1359); eyeColor = Color(hex: 0x5CE1FF)
            }

            let fillGrad = GraphicsContext.Shading.linearGradient(
                Gradient(colors: [hitFlash ? Color.white : primary, hitFlash ? Color.white.opacity(0.85) : secondary]),
                startPoint: CGPoint(x: cx, y: h * 0.2),
                endPoint: CGPoint(x: cx, y: h * 0.85)
            )

            // Distinct silhouette per monster type
            switch type {
            case .bat:
                var wingL = Path()
                wingL.move(to: CGPoint(x: cx - w * 0.10, y: cy))
                wingL.addLine(to: CGPoint(x: w * 0.04, y: h * 0.28))
                wingL.addLine(to: CGPoint(x: w * 0.14, y: h * 0.64))
                wingL.closeSubpath()
                var wingR = Path()
                wingR.move(to: CGPoint(x: cx + w * 0.10, y: cy))
                wingR.addLine(to: CGPoint(x: w * 0.96, y: h * 0.28))
                wingR.addLine(to: CGPoint(x: w * 0.86, y: h * 0.64))
                wingR.closeSubpath()
                ctx.fill(wingL, with: fillGrad)
                ctx.fill(wingR, with: fillGrad)
                ctx.fill(Path(ellipseIn: CGRect(x: cx - w * 0.22, y: cy - h * 0.22, width: w * 0.44, height: h * 0.42)), with: fillGrad)
            case .golem:
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.20, y: h * 0.26, width: w * 0.60, height: h * 0.56), cornerRadius: 14), with: fillGrad)
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.08, y: h * 0.34, width: w * 0.16, height: h * 0.34), cornerRadius: 6), with: fillGrad)
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.76, y: h * 0.34, width: w * 0.16, height: h * 0.34), cornerRadius: 6), with: fillGrad)
            case .shroom:
                ctx.fill(Path(roundedRect: CGRect(x: cx - w * 0.15, y: cy, width: w * 0.30, height: h * 0.30), cornerRadius: 8), with: .color(Color(hex: 0xEADCC8)))
                var cap = Path()
                cap.addArc(center: CGPoint(x: cx, y: cy + h * 0.04), radius: w * 0.36, startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
                cap.closeSubpath()
                ctx.fill(cap, with: fillGrad)
                ctx.fill(Path(ellipseIn: CGRect(x: cx - w * 0.18, y: cy - h * 0.18, width: w * 0.10, height: w * 0.10)), with: .color(Color.white.opacity(0.65)))
                ctx.fill(Path(ellipseIn: CGRect(x: cx + w * 0.08, y: cy - h * 0.12, width: w * 0.08, height: w * 0.08)), with: .color(Color.white.opacity(0.65)))
            case .specter, .wisp:
                var body = Path()
                body.move(to: CGPoint(x: cx, y: h * 0.20))
                body.addQuadCurve(to: CGPoint(x: w * 0.78, y: h * 0.76), control: CGPoint(x: w * 0.84, y: h * 0.34))
                body.addLine(to: CGPoint(x: cx + w * 0.12, y: h * 0.68))
                body.addLine(to: CGPoint(x: cx, y: h * 0.82))
                body.addLine(to: CGPoint(x: cx - w * 0.12, y: h * 0.68))
                body.addLine(to: CGPoint(x: w * 0.22, y: h * 0.76))
                body.addQuadCurve(to: CGPoint(x: cx, y: h * 0.20), control: CGPoint(x: w * 0.16, y: h * 0.34))
                ctx.fill(body, with: fillGrad)
            default:
                // Slime / Wolf / Beetle rounded organic body
                let body = Path(roundedRect: CGRect(x: w * 0.18, y: h * 0.30, width: w * 0.64, height: h * 0.52), cornerRadius: w * 0.28)
                ctx.fill(body, with: fillGrad)
                if type == .wolf {
                    var e1 = Path(); e1.move(to: CGPoint(x: w * 0.24, y: h * 0.36)); e1.addLine(to: CGPoint(x: w * 0.18, y: h * 0.16)); e1.addLine(to: CGPoint(x: w * 0.38, y: h * 0.30)); e1.closeSubpath()
                    var e2 = Path(); e2.move(to: CGPoint(x: w * 0.76, y: h * 0.36)); e2.addLine(to: CGPoint(x: w * 0.82, y: h * 0.16)); e2.addLine(to: CGPoint(x: w * 0.62, y: h * 0.30)); e2.closeSubpath()
                    ctx.fill(e1, with: fillGrad)
                    ctx.fill(e2, with: fillGrad)
                }
            }

            // Glowing eyes
            let ey = h * 0.48
            ctx.fill(Path(ellipseIn: CGRect(x: cx - w * 0.15, y: ey, width: w * 0.10, height: w * 0.10)), with: .color(eyeColor))
            ctx.fill(Path(ellipseIn: CGRect(x: cx + w * 0.05, y: ey, width: w * 0.10, height: w * 0.10)), with: .color(eyeColor))

            // Boss golden crown
            if isBoss {
                var crown = Path()
                crown.move(to: CGPoint(x: cx - w * 0.20, y: h * 0.20))
                crown.addLine(to: CGPoint(x: cx - w * 0.24, y: h * 0.06))
                crown.addLine(to: CGPoint(x: cx - w * 0.08, y: h * 0.13))
                crown.addLine(to: CGPoint(x: cx, y: h * 0.02))
                crown.addLine(to: CGPoint(x: cx + w * 0.08, y: h * 0.13))
                crown.addLine(to: CGPoint(x: cx + w * 0.24, y: h * 0.06))
                crown.addLine(to: CGPoint(x: cx + w * 0.20, y: h * 0.20))
                crown.closeSubpath()
                ctx.fill(crown, with: .linearGradient(
                    Gradient(colors: [SolPalette.goldLight, SolPalette.gold, SolPalette.goldDeep]),
                    startPoint: CGPoint(x: cx, y: 0), endPoint: CGPoint(x: cx, y: h * 0.22)
                ))
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(hitFlash ? 0.92 : 1.0)
        .offset(x: hitFlash ? 5 : 0)
        .animation(.spring(response: 0.14, dampingFraction: 0.5), value: hitFlash)
    }
}

// MARK: - Ornate Gear Item Icon
public struct GearArtView: View {
    public let slot: GearSlot
    public let rarity: Rarity
    public var size: CGFloat = 44

    public var body: some View {
        let rc = SolPalette.rarityColor(rarity)
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(
                    RadialGradient(
                        colors: [rc.opacity(0.32), SolPalette.bg2],
                        center: .center, startRadius: 2, endRadius: size * 0.65
                    )
                )
            Image(systemName: symbolName)
                .font(.system(size: size * 0.46, weight: .bold))
                .foregroundStyle(
                    LinearGradient(colors: [.white, rc], startPoint: .top, endPoint: .bottom)
                )
                .shadow(color: rc.opacity(0.65), radius: 6)
        }
        .frame(width: size, height: size)
        .overlay(
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .strokeBorder(rc.opacity(0.85), lineWidth: 1.5)
        )
    }

    private var symbolName: String {
        switch slot {
        case .weapon: return "bolt.fill"
        case .armor: return "shield.fill"
        case .amulet: return "sparkles"
        case .ring: return "circle.hexagonpath.fill"
        }
    }
}

// MARK: - Ornate Treasure Chest Artwork
public struct ChestArtView: View {
    public let kind: ChestKind
    public var size: CGFloat = 54

    public var body: some View {
        Canvas { ctx, sz in
            let w = sz.width, h = sz.height
            let bodyColor: Color
            let trimColor: Color
            switch kind {
            case .wood: bodyColor = Color(hex: 0x7A4928); trimColor = Color(hex: 0xC99754)
            case .silver: bodyColor = Color(hex: 0x4A5B7A); trimColor = Color(hex: 0xD4E2F5)
            case .gold: bodyColor = Color(hex: 0x8F4C14); trimColor = SolPalette.goldLight
            }

            // Aura
            ctx.fill(
                Path(ellipseIn: CGRect(x: w * 0.08, y: h * 0.08, width: w * 0.84, height: h * 0.84)),
                with: .radialGradient(
                    Gradient(colors: [trimColor.opacity(0.38), .clear]),
                    center: CGPoint(x: w * 0.5, y: h * 0.5), startRadius: 2, endRadius: w * 0.45
                )
            )
            // Chest box
            let box = Path(roundedRect: CGRect(x: w * 0.16, y: h * 0.36, width: w * 0.68, height: h * 0.46), cornerRadius: 7)
            ctx.fill(box, with: .color(bodyColor))
            ctx.stroke(box, with: .color(trimColor), lineWidth: max(2, w * 0.05))
            // Lid
            let lid = Path(roundedRect: CGRect(x: w * 0.14, y: h * 0.22, width: w * 0.72, height: h * 0.20), cornerRadius: 8)
            ctx.fill(lid, with: .color(bodyColor.opacity(0.95)))
            ctx.stroke(lid, with: .color(trimColor), lineWidth: max(2, w * 0.05))
            // Lock clasp
            let clasp = Path(roundedRect: CGRect(x: w * 0.43, y: h * 0.36, width: w * 0.14, height: h * 0.18), cornerRadius: 3)
            ctx.fill(clasp, with: .color(trimColor))
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Dawn Altar Sunstone Artwork
public struct DawnAltarView: View {
    public var size: CGFloat = 112

    public var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let bob = CGFloat(sin(t * 2.0) * 4.0)
            Canvas { ctx, sz in
                let w = sz.width, h = sz.height
                let cx = w * 0.5, cy = h * 0.44 + bob

                // Radiant sun rays
                ctx.fill(
                    Path(ellipseIn: CGRect(x: 0, y: 0, width: w, height: h)),
                    with: .radialGradient(
                        Gradient(colors: [SolPalette.gold.opacity(0.42), SolPalette.ember.opacity(0.12), .clear]),
                        center: CGPoint(x: cx, y: cy), startRadius: 6, endRadius: w * 0.5
                    )
                )

                // Stone altar base
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.18, y: h * 0.78, width: w * 0.64, height: h * 0.12), cornerRadius: 6), with: .color(Color(hex: 0x2C2252)))
                ctx.fill(Path(roundedRect: CGRect(x: w * 0.26, y: h * 0.70, width: w * 0.48, height: h * 0.10), cornerRadius: 5), with: .color(Color(hex: 0x3D2F6E)))

                // Floating Sunstone crystal
                var crystal = Path()
                crystal.move(to: CGPoint(x: cx, y: cy - h * 0.26))
                crystal.addLine(to: CGPoint(x: cx + w * 0.20, y: cy - h * 0.04))
                crystal.addLine(to: CGPoint(x: cx + w * 0.13, y: cy + h * 0.22))
                crystal.addLine(to: CGPoint(x: cx - w * 0.13, y: cy + h * 0.22))
                crystal.addLine(to: CGPoint(x: cx - w * 0.20, y: cy - h * 0.04))
                crystal.closeSubpath()
                ctx.fill(crystal, with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xFFF7CC), SolPalette.gold, SolPalette.ember]),
                    startPoint: CGPoint(x: cx, y: cy - h * 0.26),
                    endPoint: CGPoint(x: cx, y: cy + h * 0.22)
                ))
                ctx.stroke(crystal, with: .color(Color.white.opacity(0.8)), lineWidth: 1.5)

                // Orbiting shards
                for i in 0..<3 {
                    let ang = t * 1.4 + Double(i) * (Double.pi * 2.0 / 3.0)
                    let ox = cx + CGFloat(cos(ang)) * w * 0.34
                    let oy = cy + CGFloat(sin(ang)) * h * 0.14
                    let sr = w * 0.055
                    ctx.fill(Path(ellipseIn: CGRect(x: ox - sr, y: oy - sr, width: sr * 2, height: sr * 2)), with: .color(SolPalette.goldLight))
                }
            }
            .frame(width: size, height: size)
        }
    }
}

// MARK: - Celebratory Particle Burst
public struct ParticleBurstView: View {
    public var color: Color = SolPalette.gold
    @State private var animate = false

    public var body: some View {
        ZStack {
            ForEach(0..<16, id: \.self) { i in
                let angle = Double(i) * (Double.pi * 2.0 / 16.0)
                Circle()
                    .fill(i % 2 == 0 ? color : SolPalette.goldLight)
                    .frame(width: i % 3 == 0 ? 8 : 5, height: i % 3 == 0 ? 8 : 5)
                    .offset(
                        x: animate ? CGFloat(cos(angle)) * 88 : 0,
                        y: animate ? CGFloat(sin(angle)) * 88 : 0
                    )
                    .opacity(animate ? 0 : 1)
                    .scaleEffect(animate ? 0.3 : 1.2)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.9)) {
                animate = true
            }
        }
    }
}
