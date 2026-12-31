import Foundation

/// Idle-game number formatting. Always Western digits (0-9) and '.' as decimal point in every language
/// (including Arabic), so numbers never change shape when the UI language changes.
public enum Num {
    private static let named = ["", "K", "M", "B", "T"]
    private static let posix = Locale(identifier: "en_US_POSIX")

    public struct Units: Equatable {
        public let h: String
        public let m: String
        public let s: String
        public init(h: String, m: String, s: String) { self.h = h; self.m = m; self.s = s }
        public static let en = Units(h: "h", m: "m", s: "s")
    }

    public static func suffix(_ tier: Int) -> String {
        precondition(tier >= 0)
        if tier < named.count { return named[tier] }
        let i = tier - named.count
        let a = Int(UnicodeScalar("a").value)
        let first = UnicodeScalar(a + (i / 26) % 26)!
        let second = UnicodeScalar(a + i % 26)!
        return "\(first)\(second)"
    }

    public static func format(_ v: Double, sci: Bool = false) -> String {
        if v.isNaN { return "0" }
        if v.isInfinite { return v > 0 ? "∞" : "-∞" }
        if v < 0 { return "-" + format(-v, sci: sci) }
        if v < 1000 { return String(Int64(floor(v + 1e-9))) }
        if sci {
            var exp = Int(floor(log10(v)))
            var mant = v / pow(10.0, Double(exp))
            if mant >= 10 { mant /= 10; exp += 1 }
            if mant < 1 { mant *= 10; exp -= 1 }
            return String(format: "%.2fe%d", locale: posix, floor(mant * 100 + 1e-6) / 100, exp)
        }
        var tier = max(1, Int(floor(log10(v) / 3.0)))
        var m = v / pow(10.0, Double(tier * 3))
        if m < 1 { tier -= 1; m *= 1000 }
        if round3(m) >= 1000.0 { m /= 1000; tier += 1 }
        let digits: String
        if m < 10 {
            digits = String(format: "%.2f", locale: posix, floor(m * 100 + 1e-6) / 100)
        } else if m < 100 {
            digits = String(format: "%.1f", locale: posix, floor(m * 10 + 1e-6) / 10)
        } else {
            digits = String(format: "%.0f", locale: posix, floor(m + 1e-6))
        }
        return digits + suffix(tier)
    }

    private static func round3(_ m: Double) -> Double {
        if m < 10 { return floor(m * 100 + 1e-6) / 100 }
        if m < 100 { return floor(m * 10 + 1e-6) / 10 }
        return floor(m + 1e-6)
    }

    public static func int(_ v: Int64) -> String {
        abs(v) < 100_000 ? String(v) : format(Double(v))
    }

    public static func int(_ v: Int) -> String {
        int(Int64(v))
    }

    public static func pct(_ fraction: Double, plus: Bool = true) -> String {
        let p = fraction * 100.0
        let s: String
        if p >= 1000 {
            s = format(p)
        } else if p == floor(p) {
            s = String(Int64(p))
        } else {
            s = String(format: "%.1f", locale: posix, p)
        }
        return (plus && p > 0 ? "+" : "") + s + "%"
    }

    public static func duration(_ seconds: Double, units: Units = .en) -> String {
        let s = Int64(max(0.0, seconds))
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        if h > 0 { return String(format: "%lld%@ %02lld%@", locale: posix, h, units.h, m, units.m) }
        if m > 0 { return String(format: "%lld%@ %02lld%@", locale: posix, m, units.m, sec, units.s) }
        return String(format: "%lld%@", locale: posix, sec, units.s)
    }

    public static func clock(_ seconds: Double) -> String {
        let s = Int64(ceil(max(0.0, seconds)))
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        if h > 0 { return String(format: "%lld:%02lld:%02lld", locale: posix, h, m, sec) }
        return String(format: "%02lld:%02lld", locale: posix, m, sec)
    }
}
