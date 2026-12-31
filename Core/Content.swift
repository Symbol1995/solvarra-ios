import Foundation

public enum Perk: String, Codable, CaseIterable {
    case bossTime = "BOSS_TIME"
    case critChance = "CRIT_CHANCE"
    case skillPower = "SKILL_POWER"
    case partyDps = "PARTY_DPS"
    case critDamage = "CRIT_DAMAGE"
    case gold = "GOLD"
    case tapDps = "TAP_DPS"
    case fewerKills = "FEWER_KILLS"
    case bossDamage = "BOSS_DAMAGE"
    case offline = "OFFLINE"
}

public struct HeroDef: Identifiable, Hashable {
    public let id: String
    public let baseCost: Double
    public let baseDps: Double
    public let unlockStage: Int
    public let perk: Perk
    public let look: Int
}

public enum Heroes {
    public static let all: [HeroDef] = [
        HeroDef(id: "brann", baseCost: 10.0, baseDps: 2.0, unlockStage: 1, perk: .bossTime, look: 0),
        HeroDef(id: "lyra", baseCost: 75.0, baseDps: 11.0, unlockStage: 3, perk: .critChance, look: 1),
        HeroDef(id: "orrin", baseCost: 650.0, baseDps: 75.0, unlockStage: 8, perk: .skillPower, look: 2),
        HeroDef(id: "sefa", baseCost: 6_000.0, baseDps: 480.0, unlockStage: 15, perk: .partyDps, look: 3),
        HeroDef(id: "vex", baseCost: 60_000.0, baseDps: 3_300.0, unlockStage: 25, perk: .critDamage, look: 4),
        HeroDef(id: "tamsin", baseCost: 650_000.0, baseDps: 24_000.0, unlockStage: 40, perk: .gold, look: 5),
        HeroDef(id: "rook", baseCost: 7.5e6, baseDps: 180_000.0, unlockStage: 60, perk: .tapDps, look: 6),
        HeroDef(id: "ysolde", baseCost: 9.0e7, baseDps: 1.4e6, unlockStage: 85, perk: .fewerKills, look: 7),
        HeroDef(id: "azhar", baseCost: 1.2e9, baseDps: 1.15e7, unlockStage: 115, perk: .bossDamage, look: 8),
        HeroDef(id: "noor", baseCost: 1.7e10, baseDps: 1.0e8, unlockStage: 150, perk: .offline, look: 9),
    ]
    private static let map: [String: HeroDef] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })
    public static func byId(_ id: String) -> HeroDef? { map[id] }
}

public enum SkillId: String, Codable, CaseIterable, Identifiable {
    case sunburst = "SUNBURST"
    case warcry = "WARCRY"
    case goldrush = "GOLDRUSH"
    case bladestorm = "BLADESTORM"
    case starfall = "STARFALL"

    public var id: String { rawValue }
    public static let maxLevel = 10

    public var unlockLevel: Int {
        switch self {
        case .sunburst: return 2
        case .warcry: return 4
        case .goldrush: return 6
        case .bladestorm: return 8
        case .starfall: return 11
        }
    }

    public var cooldown: Double {
        switch self {
        case .sunburst: return 45.0
        case .warcry: return 120.0
        case .goldrush: return 180.0
        case .bladestorm: return 150.0
        case .starfall: return 200.0
        }
    }

    public var duration: Double {
        switch self {
        case .sunburst: return 0.0
        case .warcry: return 15.0
        case .goldrush: return 20.0
        case .bladestorm: return 10.0
        case .starfall: return 15.0
        }
    }
}

public enum Branch: String, Codable, CaseIterable, Identifiable {
    case might = "MIGHT"
    case fortune = "FORTUNE"
    case time = "TIME"
    public var id: String { rawValue }
}

public enum TalentId: String, Codable, CaseIterable, Identifiable {
    case resolve = "RESOLVE"
    case ironFist = "IRON_FIST"
    case keenEye = "KEEN_EYE"
    case giantsbane = "GIANTSBANE"
    case dawnbreaker = "DAWNBREAKER"

    case gilded = "GILDED"
    case lucky = "LUCKY"
    case chestKeeper = "CHEST_KEEPER"
    case harvest = "HARVEST"
    case midasTouch = "MIDAS_TOUCH"

    case longRest = "LONG_REST"
    case dreamwork = "DREAMWORK"
    case quicken = "QUICKEN"
    case headStart = "HEAD_START"
    case patience = "PATIENCE"

    public var id: String { rawValue }

    public var branch: Branch {
        switch self {
        case .resolve, .ironFist, .keenEye, .giantsbane, .dawnbreaker: return .might
        case .gilded, .lucky, .chestKeeper, .harvest, .midasTouch: return .fortune
        case .longRest, .dreamwork, .quicken, .headStart, .patience: return .time
        }
    }

    public var maxLevel: Int {
        switch self {
        case .resolve, .gilded: return 25
        case .giantsbane, .harvest: return 20
        case .ironFist, .keenEye, .lucky, .quicken, .headStart: return 10
        case .longRest, .dreamwork: return 8
        case .dawnbreaker, .chestKeeper, .midasTouch, .patience: return 5
        }
    }

    public var baseCost: Double {
        switch self {
        case .resolve, .gilded: return 1.0
        case .ironFist, .keenEye, .longRest: return 2.0
        case .lucky, .dreamwork, .quicken: return 3.0
        case .giantsbane, .chestKeeper: return 4.0
        case .headStart, .patience: return 5.0
        case .harvest: return 6.0
        case .dawnbreaker, .midasTouch: return 30.0
        }
    }

    public var growth: Double {
        switch self {
        case .resolve, .gilded: return 1.32
        case .giantsbane: return 1.35
        case .ironFist, .keenEye, .harvest: return 1.4
        case .lucky, .quicken: return 1.45
        case .longRest, .dreamwork, .headStart: return 1.5
        case .patience: return 1.6
        case .chestKeeper: return 1.7
        case .dawnbreaker, .midasTouch: return 2.2
        }
    }

    public var requires: TalentId? {
        switch self {
        case .resolve, .gilded, .longRest: return nil
        case .ironFist, .keenEye: return .resolve
        case .giantsbane: return .keenEye
        case .dawnbreaker: return .giantsbane
        case .lucky, .chestKeeper: return .gilded
        case .harvest: return .lucky
        case .midasTouch: return .harvest
        case .dreamwork, .quicken: return .longRest
        case .headStart: return .quicken
        case .patience: return .dreamwork
        }
    }

    public var col: Int {
        switch self {
        case .resolve, .dawnbreaker, .gilded, .midasTouch, .longRest: return 1
        case .ironFist, .lucky, .harvest, .dreamwork, .patience: return 0
        case .keenEye, .giantsbane, .chestKeeper, .quicken, .headStart: return 2
        }
    }

    public var row: Int {
        switch self {
        case .resolve, .gilded, .longRest: return 0
        case .ironFist, .keenEye, .lucky, .chestKeeper, .dreamwork, .quicken: return 1
        case .giantsbane, .harvest, .headStart, .patience: return 2
        case .dawnbreaker, .midasTouch: return 3
        }
    }

    public func cost(level: Int) -> Int64 {
        Int64(ceil(baseCost * pow(growth, Double(level))))
    }
}

public enum MonsterType: String, Codable, CaseIterable {
    case slime = "SLIME"
    case bat = "BAT"
    case wolf = "WOLF"
    case golem = "GOLEM"
    case wisp = "WISP"
    case beetle = "BEETLE"
    case shroom = "SHROOM"
    case specter = "SPECTER"
}

public enum Region: String, Codable, CaseIterable, Identifiable {
    case meadow = "MEADOW"
    case fen = "FEN"
    case dunes = "DUNES"
    case frost = "FROST"
    case caverns = "CAVERNS"
    case cinder = "CINDER"
    case skyreef = "SKYREEF"
    case gloam = "GLOAM"

    public var id: String { rawValue }
    public static let stagesPerRegion = 20

    public var types: [MonsterType] {
        switch self {
        case .meadow: return [.slime, .beetle, .shroom]
        case .fen: return [.slime, .wisp, .shroom]
        case .dunes: return [.beetle, .golem, .bat]
        case .frost: return [.wolf, .wisp, .golem]
        case .caverns: return [.bat, .shroom, .specter]
        case .cinder: return [.golem, .wolf, .beetle]
        case .skyreef: return [.bat, .wisp, .slime]
        case .gloam: return [.specter, .wolf, .wisp]
        }
    }

    public static func of(stage: Int) -> Region {
        let idx = (max(1, stage) - 1) / stagesPerRegion
        return allCases[idx % allCases.count]
    }

    public static func cycle(stage: Int) -> Int {
        (max(1, stage) - 1) / (stagesPerRegion * allCases.count) + 1
    }
}

public enum GearSlot: String, Codable, CaseIterable, Identifiable {
    case weapon = "WEAPON"
    case armor = "ARMOR"
    case amulet = "AMULET"
    case ring = "RING"
    public var id: String { rawValue }
}

public enum Rarity: Int, Codable, CaseIterable, Comparable, Identifiable {
    case common = 0
    case uncommon = 1
    case rare = 2
    case epic = 3
    case legendary = 4
    case mythic = 5

    public var id: Int { rawValue }
    public static func < (lhs: Rarity, rhs: Rarity) -> Bool { lhs.rawValue < rhs.rawValue }

    public var key: String {
        switch self {
        case .common: return "COMMON"
        case .uncommon: return "UNCOMMON"
        case .rare: return "RARE"
        case .epic: return "EPIC"
        case .legendary: return "LEGENDARY"
        case .mythic: return "MYTHIC"
        }
    }

    public var mult: Double {
        switch self {
        case .common: return 1.0
        case .uncommon: return 1.8
        case .rare: return 3.2
        case .epic: return 5.6
        case .legendary: return 10.0
        case .mythic: return 18.0
        }
    }

    public var maxLevel: Int {
        switch self {
        case .common: return 5
        case .uncommon: return 10
        case .rare: return 15
        case .epic: return 20
        case .legendary: return 25
        case .mythic: return 30
        }
    }

    public var hexColor: UInt32 {
        switch self {
        case .common: return 0xB8C0CC
        case .uncommon: return 0x5BD47A
        case .rare: return 0x4FA3FF
        case .epic: return 0xB46CFF
        case .legendary: return 0xFFB43B
        case .mythic: return 0xFF5470
        }
    }
}

public enum ChestKind: String, Codable, CaseIterable, Identifiable {
    case wood = "WOOD"
    case silver = "SILVER"
    case gold = "GOLD"
    public var id: String { rawValue }

    public var items: Int {
        switch self {
        case .wood: return 1
        case .silver: return 2
        case .gold: return 3
        }
    }

    public var weights: [Int] {
        switch self {
        case .wood: return [60, 28, 10, 2, 0, 0]
        case .silver: return [28, 38, 24, 8, 2, 0]
        case .gold: return [0, 28, 42, 22, 7, 1]
        }
    }

    public var goldSeconds: Double {
        switch self {
        case .wood: return 120.0
        case .silver: return 300.0
        case .gold: return 900.0
        }
    }

    public var gemsMin: Int {
        switch self {
        case .wood: return 0
        case .silver: return 2
        case .gold: return 5
        }
    }

    public var gemsMax: Int {
        switch self {
        case .wood: return 3
        case .silver: return 6
        case .gold: return 12
        }
    }
}

public enum Metric: String, Codable, CaseIterable {
    case maxStage = "MAX_STAGE"
    case kills = "KILLS"
    case bosses = "BOSSES"
    case taps = "TAPS"
    case gold = "GOLD"
    case rekindles = "REKINDLES"
    case heroLevels = "HERO_LEVELS"
    case chests = "CHESTS"
    case items = "ITEMS"
    case commander = "COMMANDER"
    case skills = "SKILLS"
    case loginDays = "LOGIN_DAYS"
}

public struct AchievementDef: Identifiable, Hashable {
    public let id: String
    public let metric: Metric
    public let tier: Int
    public let target: Double
    public let gems: Int64
}

public enum Achievements {
    private static let tiers: [(Metric, [Double])] = [
        (.maxStage, [10, 25, 50, 100, 150, 200, 300, 500]),
        (.kills, [100, 1_000, 10_000, 100_000, 1e6]),
        (.bosses, [5, 25, 100, 500, 2_000]),
        (.taps, [500, 5_000, 50_000, 250_000]),
        (.gold, [1e4, 1e8, 1e12, 1e18, 1e24, 1e33]),
        (.rekindles, [1, 5, 25, 100]),
        (.heroLevels, [100, 1_000, 5_000, 20_000]),
        (.chests, [5, 25, 100, 500]),
        (.items, [5, 50, 250]),
        (.commander, [5, 10, 25, 50, 100]),
        (.skills, [10, 100, 1_000]),
        (.loginDays, [3, 7, 30, 100]),
    ]

    public static let all: [AchievementDef] = tiers.flatMap { (m, ts) in
        ts.enumerated().map { (i, t) in
            let g = Int64(5 + 5 * i + (i >= 3 ? 10 * (i - 2) : 0))
            return AchievementDef(id: "\(m.rawValue)_\(i + 1)", metric: m, tier: i + 1, target: t, gems: g)
        }
    }
}

public enum QuestKind: String, Codable, CaseIterable {
    case kill = "KILL"
    case tap = "TAP"
    case boss = "BOSS"
    case skill = "SKILL"
    case heroLevels = "HERO_LEVELS"
    case chest = "CHEST"
    case stages = "STAGES"

    public var target: Int {
        switch self {
        case .kill: return 200
        case .tap: return 400
        case .boss: return 6
        case .skill: return 6
        case .heroLevels: return 60
        case .chest: return 1
        case .stages: return 15
        }
    }
}

public enum LoginReward: String, Codable, CaseIterable {
    case gold10m = "GOLD_10M"
    case gems15 = "GEMS_15"
    case woodChest = "WOOD_CHEST"
    case gems25 = "GEMS_25"
    case gold30m = "GOLD_30M"
    case silverChest = "SILVER_CHEST"
    case gems60GoldChest = "GEMS_60_GOLD_CHEST"
}
