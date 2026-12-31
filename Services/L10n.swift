import SwiftUI

public enum AppLang: String, CaseIterable, Identifiable {
    case system = ""
    case en = "en"
    case de = "de"
    case ar = "ar"

    public var id: String { rawValue }
    public var displayName: String {
        switch self {
        case .system: return L10n.tr("lang_system")
        case .en: return "English"
        case .de: return "Deutsch"
        case .ar: return "العربية"
        }
    }
}

public enum L10n {
    public static var overrideCode: String = ""

    private static var activeBundle: Bundle {
        let code = overrideCode.isEmpty ? (Locale.preferredLanguages.first?.prefix(2).lowercased() ?? "en") : overrideCode
        if let path = Bundle.main.path(forResource: String(code), ofType: "lproj"),
           let b = Bundle(path: path) {
            return b
        }
        if let path = Bundle.main.path(forResource: "en", ofType: "lproj"),
           let b = Bundle(path: path) {
            return b
        }
        return .main
    }

    public static var activeLanguageCode: String {
        let code = overrideCode.isEmpty ? (Locale.preferredLanguages.first?.prefix(2).lowercased() ?? "en") : overrideCode
        return code == "de" ? "de_DE" : (code == "ar" ? "ar" : "en_US")
    }

    public static var isRTL: Bool {
        let code = overrideCode.isEmpty ? (Locale.preferredLanguages.first?.prefix(2).lowercased() ?? "en") : overrideCode
        return code == "ar"
    }

    public static var durationUnits: Num.Units {
        Num.Units(h: tr("unit_h"), m: tr("unit_m"), s: tr("unit_s"))
    }

    public static func tr(_ key: String) -> String {
        activeBundle.localizedString(forKey: key, value: key, table: "Localizable")
    }

    public static func fmt(_ key: String, _ args: CVarArg...) -> String {
        let template = tr(key)
        // Every placeholder in the localized strings is %@ (an object). Passing a raw
        // Int/Double for %@ makes Foundation dereference it as a pointer and crash
        // (SIGSEGV), so box numbers as strings before formatting.
        let boxed: [CVarArg] = args.map { arg in
            switch arg {
            case let s as String: return s as NSString
            case let s as NSString: return s
            case let i as Int: return String(i) as NSString
            case let i as Int64: return String(i) as NSString
            case let i as Int32: return String(i) as NSString
            case let i as UInt: return String(i) as NSString
            case let d as Double: return String(d) as NSString
            case let f as Float: return String(f) as NSString
            default: return String(describing: arg) as NSString
            }
        }
        return String(format: template, locale: Locale(identifier: "en_US_POSIX"), arguments: boxed)
    }

    public static func heroName(_ id: String) -> String { tr("hero_\(id)") }
    public static func heroClass(_ id: String) -> String { tr("class_\(id)") }
    public static func regionName(_ r: Region) -> String { tr("region_\(r.rawValue)") }
    public static func regionBossName(_ r: Region) -> String { tr("rboss_\(r.rawValue)") }
    public static func monsterName(_ m: MonsterType) -> String { tr("mon_\(m.rawValue)") }
    public static func skillName(_ id: SkillId) -> String { tr("skill_\(id.rawValue)") }
    public static func skillDesc(_ id: SkillId) -> String { tr("skilld_\(id.rawValue)") }
    public static func branchName(_ b: Branch) -> String { tr("branch_\(b.rawValue)") }
    public static func talentName(_ t: TalentId) -> String { tr("talent_\(t.rawValue)") }
    public static func talentDesc(_ t: TalentId) -> String {
        let step: String
        switch t {
        case .resolve: step = "+25%"
        case .ironFist: step = "+0.5%"
        case .keenEye: step = "+1%"
        case .giantsbane: step = "+15%"
        case .dawnbreaker: step = "1.5"
        case .gilded: step = "+20%"
        case .lucky: step = "+2%"
        case .chestKeeper: step = "10%"
        case .harvest: step = "+10%"
        case .midasTouch: step = "1.5"
        case .longRest: step = "+1" + durationUnits.h
        case .dreamwork: step = "+5%"
        case .quicken: step = "\u{2212}4%"
        case .headStart: step = "5"
        case .patience: step = "+2" + durationUnits.s
        }
        return fmt("talentd_\(t.rawValue)", step)
    }

    /// Skill description with the current level's values filled in (matches Android SkillDialog).
    public static func skillDesc(_ id: SkillId, level: Int, state: GameState) -> String {
        let l = max(1, level)
        let dur = Num.duration(id.duration, units: durationUnits)
        func mult(_ x: Double) -> String {
            var s = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), x)
            while s.hasSuffix("0") { s.removeLast() }
            if s.hasSuffix(".") { s.removeLast() }
            return s
        }
        switch id {
        case .sunburst:
            return fmt("skilld_\(id.rawValue)", mult(Double(20 + 5 * l) * (1.0 + Engine.perk(state, .skillPower))))
        case .warcry, .goldrush:
            return fmt("skilld_\(id.rawValue)", mult(2 + 0.25 * Double(l - 1)), dur)
        case .bladestorm:
            return fmt("skilld_\(id.rawValue)", Num.int(Int64(8 + l)), dur)
        case .starfall:
            return fmt("skilld_\(id.rawValue)", "+40%", "+" + mult(1.0 + 0.1 * Double(l - 1)) + "\u{00D7}", dur)
        }
    }
    public static func slotName(_ s: GearSlot) -> String { tr("slot_\(s.rawValue)") }
    public static func slotStat(_ s: GearSlot) -> String { tr("stat_\(s.rawValue)").replacingOccurrences(of: "%1$@", with: "").trimmingCharacters(in: .whitespaces) }
    public static func rarityName(_ r: Rarity) -> String { tr("rarity_\(r.key)") }
    public static func chestName(_ k: ChestKind) -> String { tr("chest_\(k.rawValue)") }
    public static func gearName(_ item: GearItem) -> String { tr("gear_\(item.slot.rawValue)_\(item.variant % 4)") }
    public static func loginRewardName(_ r: LoginReward) -> String { tr("login_\(r.rawValue)") }
    public static func questTitle(_ q: QuestState) -> String { fmt("quest_\(q.kind.rawValue)", q.target) }
    public static func achName(_ a: AchievementDef) -> String {
        fmt("ach_title_fmt", tr("ach_\(a.metric.rawValue)"), a.tier)
    }
    public static func achDesc(_ a: AchievementDef) -> String {
        fmt("achd_\(a.metric.rawValue)", Num.format(a.target))
    }

    public static func perkText(_ p: Perk, value: Double) -> String {
        let formatted: String
        switch p {
        case .bossTime, .fewerKills:
            formatted = Num.int(Int(value))
        case .critDamage:
            formatted = String(format: "%.2f", locale: Locale(identifier: "en_US_POSIX"), value)
        default:
            formatted = Num.pct(value, plus: false)
        }
        return fmt("perk_\(p.rawValue)", formatted)
    }
}
