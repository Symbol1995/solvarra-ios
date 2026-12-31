import Foundation

public struct GearItem: Codable, Identifiable, Equatable, Hashable {
    public var id: Int64
    public var slot: GearSlot
    public var rarity: Rarity
    public var level: Int = 1
    public var variant: Int = 0
}

public struct SkillState: Codable, Equatable {
    public var level: Int = 1
    public var readyAt: Double = 0.0
    public var activeUntil: Double = 0.0
}

public struct QuestState: Codable, Equatable, Identifiable {
    public var kind: QuestKind
    public var target: Int
    public var progress: Int = 0
    public var claimed: Bool = false
    public var id: String { kind.rawValue }
    public var done: Bool { progress >= target }
}

public struct Stats: Codable, Equatable {
    public var kills: Int64 = 0
    public var bosses: Int64 = 0
    public var taps: Int64 = 0
    public var goldEarned: Double = 0.0
    public var rekindles: Int = 0
    public var heroLevels: Int64 = 0
    public var chests: Int64 = 0
    public var items: Int64 = 0
    public var skillsUsed: Int64 = 0
    public var loginDays: Int = 0
    public var playSeconds: Double = 0.0
    public var stagesCleared: Int64 = 0
}

public struct ClockState: Codable, Equatable {
    public var wall: Int64 = 0
    public var realtime: Int64 = 0
    public var maxWall: Int64 = 0
}

public struct GameState: Codable, Equatable {
    public var version: Int = 1
    public var seed: UInt64 = 0x5017A2A
    // currencies
    public var gold: Double = 0.0
    public var gems: Int64 = 0
    public var shards: Int64 = 0
    public var shardsTotal: Int64 = 0
    public var essence: Int64 = 0
    // march
    public var stage: Int = 1
    public var maxStage: Int = 1
    public var maxStageEver: Int = 1
    public var kills: Int = 0
    public var monsterHp: Double = -1.0
    public var monsterMaxHp: Double = 1.0
    public var monsterIndex: Int64 = 0
    public var respawn: Double = 0.0
    public var bossActive: Bool = false
    public var bossTimeLeft: Double = 0.0
    public var farming: Bool = false
    public var time: Double = 0.0
    // party
    public var heroes: [String: Int] = ["brann": 1]
    public var tapLevel: Int = 1
    public var cmdLevel: Int = 1
    public var cmdXp: Double = 0.0
    public var skills: [SkillId: SkillState] = [:]
    // rekindle
    public var talents: [TalentId: Int] = [:]
    // gear
    public var items: [GearItem] = []
    public var equipped: [GearSlot: Int64] = [:]
    public var nextItemId: Int64 = 1
    // boosts
    public var boostLeft: Double = 0.0
    public var bossBonus: Double = 1.0
    // timers
    public var nextFreeChestAt: Int64 = 0
    public var nextAdChestAt: Int64 = 0
    public var offlineCapUpgrades: Int = 0
    // daily
    public var loginDay: Int64 = -1
    public var loginCount: Int = 0
    public var questDay: Int64 = -1
    public var quests: [QuestState] = []
    public var questBonusClaimed: Bool = false
    public var achievementsClaimed: Set<String> = []
    public var stats: Stats = Stats()
    public var clock: ClockState = ClockState()

    public func heroLevel(_ id: String) -> Int { heroes[id] ?? 0 }
    public func talent(_ id: TalentId) -> Int { talents[id] ?? 0 }
    public func skill(_ id: SkillId) -> SkillState { skills[id] ?? SkillState() }
    public func item(_ id: Int64?) -> GearItem? {
        guard let id else { return nil }
        return items.first { $0.id == id }
    }
    public func equippedItem(_ slot: GearSlot) -> GearItem? { item(equipped[slot]) }
    public var isBossStage: Bool { Engine.isBossStage(stage) }
}

public enum Ev: Equatable {
    case hit(dmg: Double, crit: Bool)
    case kill(gold: Double, boss: Bool, type: MonsterType)
    case stageUp(stage: Int, newRegion: Bool)
    case bossFailed
    case drop(item: GearItem, salvaged: Bool)
    case skillUsed(id: SkillId, dmg: Double)
    case gems(Int64)
    case levelUp(Int)
}

public struct ChestResult: Identifiable, Equatable {
    public let id = UUID()
    public let kind: ChestKind
    public let items: [GearItem]
    public let gold: Double
    public let gems: Int64
    public let salvagedEssence: Int64
}

public struct OfflineReward: Identifiable, Equatable {
    public let id = UUID()
    public let seconds: Double
    public let cappedSeconds: Double
    public let gold: Double
    public let xp: Double
    public let kills: Int64
    public var worthShowing: Bool { cappedSeconds >= 60 && gold > 0 }
}

public enum ClockGuard {
    public static let toleranceMs: Int64 = 2 * 60_000

    public struct Result {
        public let offlineMs: Int64
        public let clock: ClockState
    }

    public static func elapsed(prev: ClockState, nowWall: Int64, nowRealtime: Int64) -> Result {
        let next = ClockState(wall: nowWall, realtime: nowRealtime, maxWall: max(prev.maxWall, nowWall))
        if prev.wall <= 0 { return Result(offlineMs: 0, clock: next) }
        let start = max(prev.wall, prev.maxWall)
        var delta = nowWall - start
        if nowRealtime >= prev.realtime && prev.realtime > 0 {
            delta = min(delta, nowRealtime - prev.realtime + toleranceMs)
        }
        return Result(offlineMs: max(0, delta), clock: next)
    }

    public static func effectiveNow(clock: ClockState, nowWall: Int64) -> Int64 {
        max(nowWall, clock.maxWall)
    }
}

public enum AdGate {
    public static func shouldInitSdk(canRequestAds: Bool, consentError: Bool) -> Bool {
        canRequestAds || consentError
    }

    public static func showAds(isPro: Bool, forceHidden: Bool, mayRequestAds: Bool, sdkReady: Bool) -> Bool {
        !isPro && !forceHidden && mayRequestAds && sdkReady
    }

    public static func rewardedAllowed(forceHidden: Bool, mayRequestAds: Bool, sdkReady: Bool) -> Bool {
        !forceHidden && mayRequestAds && sdkReady
    }
}

public struct AdPacing: Equatable {
    public var breaksTotal: Int = 0
    public var breaksSinceAd: Int = 0
    public var lastShownAtMs: Int64 = Int64.min / 2
    public var everyNth: Int = 3
    public var minIntervalMs: Int64 = 5 * 60_000
    public var minBreaks: Int = 3
    public var graceMs: Int64 = 3 * 60_000

    public mutating func onBreak() {
        breaksTotal += 1
        breaksSinceAd += 1
    }

    public func shouldShow(nowMs: Int64, sessionStartMs: Int64, bossFight: Bool) -> Bool {
        !bossFight
            && breaksTotal >= minBreaks
            && breaksSinceAd >= everyNth
            && nowMs - lastShownAtMs >= minIntervalMs
            && nowMs - sessionStartMs >= graceMs
    }

    public mutating func onShown(nowMs: Int64) {
        breaksSinceAd = 0
        lastShownAtMs = nowMs
    }
}
