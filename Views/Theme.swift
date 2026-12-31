import SwiftUI

public enum SolPalette {
    public static let bgDeep = Color(hex: 0x0B0816)
    public static let bg = Color(hex: 0x110C22)
    public static let bg2 = Color(hex: 0x1A1333)
    public static let panel = Color(hex: 0x20183D)
    public static let panelHigh = Color(hex: 0x2B2152)
    public static let stroke = Color(hex: 0x45367A)
    public static let strokeGold = Color(hex: 0xF5B942).opacity(0.45)

    public static let gold = Color(hex: 0xF5B942)
    public static let goldLight = Color(hex: 0xFFE596)
    public static let goldDeep = Color(hex: 0xC8731E)
    public static let ember = Color(hex: 0xFF6B3D)
    public static let emberDeep = Color(hex: 0xB83227)
    public static let teal = Color(hex: 0x45E0CC)
    public static let violet = Color(hex: 0x9F7BFF)
    public static let gem = Color(hex: 0x5CE1FF)
    public static let shard = Color(hex: 0xFFD56B)
    public static let essence = Color(hex: 0xC77DFF)

    public static let text = Color(hex: 0xF7F2FF)
    public static let muted = Color(hex: 0xCFC6E8)
    public static let good = Color(hex: 0x5BD47A)
    public static let bad = Color(hex: 0xFF5470)

    public static let bgGradient = LinearGradient(
        colors: [bgDeep, bg, Color(hex: 0x160F2D)],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let goldGradient = LinearGradient(
        colors: [goldLight, gold, goldDeep],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let emberGradient = LinearGradient(
        colors: [Color(hex: 0xFF964F), ember, emberDeep],
        startPoint: .top,
        endPoint: .bottom
    )

    public static let arcaneGradient = LinearGradient(
        colors: [Color(hex: 0x6B52CC), Color(hex: 0x3F2B8A)],
        startPoint: .top,
        endPoint: .bottom
    )

    public static func rarityColor(_ r: Rarity) -> Color {
        Color(hex: r.hexColor)
    }
}

public extension Color {
    init(hex: UInt32, alpha: Double = 1.0) {
        let r = Double((hex >> 16) & 0xFF) / 255.0
        let g = Double((hex >> 8) & 0xFF) / 255.0
        let b = Double(hex & 0xFF) / 255.0
        self.init(.sRGB, red: r, green: g, blue: b, opacity: alpha)
    }
}

public enum SolFont {
    private static let minimumSize: CGFloat = 11
    public static func display(_ requestedSize: CGFloat) -> Font {
        let size = max(requestedSize, minimumSize)
        return L10n.isRTL ? .system(size: size, weight: .bold, design: .serif) : .custom("Cinzel", size: size).weight(.bold)
    }

    public static func heading(_ requestedSize: CGFloat) -> Font {
        let size = max(requestedSize, minimumSize)
        return L10n.isRTL ? .system(size: size, weight: .semibold, design: .serif) : .custom("Cinzel", size: size).weight(.semibold)
    }

    public static func body(_ requestedSize: CGFloat, weight: Font.Weight = .regular) -> Font {
        let size = max(requestedSize, minimumSize)
        return .system(size: size, weight: weight, design: .rounded)
    }

    public static func number(_ requestedSize: CGFloat, weight: Font.Weight = .bold) -> Font {
        let size = max(requestedSize, minimumSize)
        return .system(size: size, weight: weight, design: .rounded).monospacedDigit()
    }
}

public struct FantasyCard<Content: View>: View {
    public var borderColor: Color = SolPalette.stroke
    public var glowColor: Color? = nil
    public var padding: CGFloat = 14
    public var cornerRadius: CGFloat = 18
    @ViewBuilder public let content: () -> Content

    public init(
        borderColor: Color = SolPalette.stroke,
        glowColor: Color? = nil,
        padding: CGFloat = 14,
        cornerRadius: CGFloat = 18,
        @ViewBuilder content: @escaping () -> Content
    ) {
        self.borderColor = borderColor
        self.glowColor = glowColor
        self.padding = padding
        self.cornerRadius = cornerRadius
        self.content = content
    }

    public var body: some View {
        content()
            .padding(padding)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [SolPalette.panelHigh.opacity(0.88), SolPalette.panel.opacity(0.95)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .strokeBorder(
                            LinearGradient(
                                colors: [Color.white.opacity(0.18), borderColor.opacity(0.75), borderColor.opacity(0.35)],
                                startPoint: .top,
                                endPoint: .bottom
                            ),
                            lineWidth: 1.2
                        )
                }
            )
            .shadow(color: (glowColor ?? Color.black).opacity(glowColor == nil ? 0.35 : 0.28), radius: glowColor == nil ? 10 : 14, y: 4)
    }
}

public struct GoldButtonStyle: ButtonStyle {
    public var enabled: Bool = true
    public var compact: Bool = false

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(SolFont.body(compact ? 13 : 15, weight: .bold))
            .foregroundStyle(enabled ? Color(hex: 0x261400) : SolPalette.muted)
            .padding(.horizontal, compact ? 12 : 18)
            .padding(.vertical, compact ? 8 : 12)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: compact ? 12 : 14, style: .continuous)
                        .fill(enabled ? AnyShapeStyle(SolPalette.goldGradient) : AnyShapeStyle(SolPalette.panelHigh.opacity(0.7)))
                    if enabled {
                        RoundedRectangle(cornerRadius: compact ? 12 : 14, style: .continuous)
                            .strokeBorder(SolPalette.goldLight.opacity(0.8), lineWidth: 1)
                    } else {
                        RoundedRectangle(cornerRadius: compact ? 12 : 14, style: .continuous)
                            .strokeBorder(SolPalette.stroke.opacity(0.6), lineWidth: 1)
                    }
                }
            )
            .shadow(color: enabled ? SolPalette.gold.opacity(0.32) : .clear, radius: 8, y: 3)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

public struct EmberButtonStyle: ButtonStyle {
    public var enabled: Bool = true

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(SolFont.body(15, weight: .bold))
            .foregroundStyle(enabled ? Color.white : SolPalette.muted)
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(enabled ? AnyShapeStyle(SolPalette.emberGradient) : AnyShapeStyle(SolPalette.panelHigh.opacity(0.7)))
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .strokeBorder(enabled ? Color.white.opacity(0.35) : SolPalette.stroke, lineWidth: 1.1)
                }
            )
            .shadow(color: enabled ? SolPalette.ember.opacity(0.4) : .clear, radius: 12, y: 4)
            .scaleEffect(configuration.isPressed ? 0.97 : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

public struct ShimmerProgressBar: View {
    public let progress: Double
    public let tint: Color
    public var height: CGFloat = 10
    @State private var shimmerPhase: CGFloat = -0.6

    public var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let clamped = max(0, min(1, progress))
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.black.opacity(0.45))
                Capsule()
                    .fill(
                        LinearGradient(
                            colors: [tint.opacity(0.85), tint, tint.opacity(0.9)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: max(clamped > 0 ? height : 0, w * clamped))
                    .overlay(
                        LinearGradient(
                            colors: [.clear, Color.white.opacity(0.4), .clear],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                        .frame(width: max(24, w * 0.28))
                        .offset(x: shimmerPhase * w)
                        .mask(Capsule())
                    )
                    .animation(.easeOut(duration: 0.18), value: clamped)
                Capsule()
                    .strokeBorder(Color.white.opacity(0.14), lineWidth: 0.8)
            }
        }
        .frame(height: height)
        .onAppear {
            withAnimation(.linear(duration: 2.2).repeatForever(autoreverses: false)) {
                shimmerPhase = 1.2
            }
        }
    }
}

public enum CurrencyKind {
    case gold, gem, shard, essence
}

/// Custom-drawn dark-fantasy vector currency medallion (no emoji).
public struct CurrencyIcon: View {
    public let kind: CurrencyKind
    public var size: CGFloat = 18

    public var body: some View {
        Canvas { ctx, sz in
            let rect = CGRect(origin: .zero, size: sz)
            let cx = rect.midX, cy = rect.midY, r = min(sz.width, sz.height) * 0.45
            switch kind {
            case .gold:
                let outer = Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
                ctx.fill(outer, with: .linearGradient(
                    Gradient(colors: [SolPalette.goldLight, SolPalette.gold, SolPalette.goldDeep]),
                    startPoint: CGPoint(x: 0, y: 0),
                    endPoint: CGPoint(x: sz.width, y: sz.height)
                ))
                ctx.stroke(outer, with: .color(Color(hex: 0x7A4208)), lineWidth: max(1, size * 0.08))
                let innerR = r * 0.52
                let inner = Path(ellipseIn: CGRect(x: cx - innerR, y: cy - innerR, width: innerR * 2, height: innerR * 2))
                ctx.stroke(inner, with: .color(Color(hex: 0xFFF3C4).opacity(0.85)), lineWidth: max(0.8, size * 0.06))
                let bar = Path(roundedRect: CGRect(x: cx - r * 0.12, y: cy - r * 0.36, width: r * 0.24, height: r * 0.72), cornerRadius: 1)
                ctx.fill(bar, with: .color(Color(hex: 0x8F4C08)))
            case .gem:
                var p = Path()
                p.move(to: CGPoint(x: cx, y: cy - r))
                p.addLine(to: CGPoint(x: cx + r * 0.85, y: cy - r * 0.15))
                p.addLine(to: CGPoint(x: cx, y: cy + r))
                p.addLine(to: CGPoint(x: cx - r * 0.85, y: cy - r * 0.15))
                p.closeSubpath()
                ctx.fill(p, with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xB8F5FF), SolPalette.gem, Color(hex: 0x1A7BB8)]),
                    startPoint: CGPoint(x: cx, y: cy - r),
                    endPoint: CGPoint(x: cx, y: cy + r)
                ))
                ctx.stroke(p, with: .color(Color.white.opacity(0.7)), lineWidth: max(0.8, size * 0.06))
            case .shard:
                var p = Path()
                p.move(to: CGPoint(x: cx, y: cy - r * 1.05))
                p.addLine(to: CGPoint(x: cx + r * 0.65, y: cy - r * 0.1))
                p.addLine(to: CGPoint(x: cx + r * 0.35, y: cy + r * 0.95))
                p.addLine(to: CGPoint(x: cx - r * 0.45, y: cy + r * 0.85))
                p.addLine(to: CGPoint(x: cx - r * 0.65, y: cy - r * 0.15))
                p.closeSubpath()
                ctx.fill(p, with: .linearGradient(
                    Gradient(colors: [Color(hex: 0xFFF4B8), SolPalette.shard, SolPalette.ember]),
                    startPoint: CGPoint(x: cx, y: cy - r),
                    endPoint: CGPoint(x: cx, y: cy + r)
                ))
                ctx.stroke(p, with: .color(Color.white.opacity(0.75)), lineWidth: max(0.8, size * 0.06))
            case .essence:
                let orb = Path(ellipseIn: CGRect(x: cx - r * 0.88, y: cy - r * 0.88, width: r * 1.76, height: r * 1.76))
                ctx.fill(orb, with: .radialGradient(
                    Gradient(colors: [Color(hex: 0xF5D0FF), SolPalette.essence, Color(hex: 0x5E1F9E)]),
                    center: CGPoint(x: cx - r * 0.25, y: cy - r * 0.25),
                    startRadius: 1,
                    endRadius: r
                ))
                ctx.stroke(orb, with: .color(Color.white.opacity(0.55)), lineWidth: max(0.8, size * 0.06))
            }
        }
        .frame(width: size, height: size)
    }
}
