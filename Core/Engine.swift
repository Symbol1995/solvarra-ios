import Foundation

/// All game rules of Solvarra as pure functions on GameState. 100% parity with Android Engine.kt.
public enum Engine {
    public static let respawnTime = 0.35
    public static let bossTimeBase = 30.0
    public static let killsPerStageBase = 10
    public static let heroGrowth = 1.08
    public static let tapGrowth = 1.09
    public static let baseOfflineHours = 8
    public static let maxCapUpgrades = 8
    public static let baseOfflineEff = 0.5
    public static let freeChestMs: Int64 = 4 * 3_600_000
    public static let adChestMs: Int64 = 20 * 60_000
    public static let boostSeconds = 600.0
    public static let boostMax = 1_800.0
    public static let gemChestCost: Int64 = 80
    public static let maxItems = 40
    public static let rekindleMinStage = 60
    public static let rallyBonus = 2.0
    public static let rallyExtraTime = 15.0
    public static let questGems: Int64 = 10
    public static let questBonusGems: Int64 = 20

    public static func isBossStage(_ s: Int) -> Bool { s % 5 == 0 }
    public static func isRegionBoss(_ s: Int) -> Bool { s % Region.stagesPerRegion == 0 }

    // MARK: - Monsters
    public static func monsterHp(_ s: Int) -> Double {
        let a = min(s, 100) - 1
        let b = max(0, s - 100)
        return (10.0 * pow(1.16, Double(a)) + 4.0 * Double(s - 1)) * pow(1.17, Double(b))
    }

    public static func bossHp(_ s: Int) -> Double {
        monsterHp(s) * (isRegionBoss(s) ? 14.0 : 8.0)
    }

    public static func goldPerKill(_ s: Int) -> Double {
        monsterHp(s) * 0.05 + 1.0
    }

    public static func bossGold(_ s: Int) -> Double {
        goldPerKill(s) * (isRegionBoss(s) ? 20.0 : 8.0)
    }

    public static func xpPerKill(_ s: Int) -> Double {
        pow(1.06, Double(s))
    }

    public static func monsterType(stage: Int, index: Int64) -> MonsterType {
        let r = Region.of(stage: stage)
        if isBossStage(stage) {
            return r.types[(stage / 5) % r.types.count]
        }
        let raw = Int((index &* 7 &+ Int64(stage)) % Int64(r.types.count))
        let safe = (raw + r.types.count) % r.types.count
        return r.types[safe]
    }

    // MARK: - Heroes
    public static func heroUnlocked(_ st: GameState, _ h: HeroDef) -> Bool {
        st.maxStageEver >= h.unlockStage || st.heroLevel(h.id) > 0
    }

    public static func heroCost(_ h: HeroDef, level: Int, n: Int = 1) -> Double {
        let r = heroGrowth
        return h.baseCost * pow(r, Double(level)) * (pow(r, Double(n)) - 1.0) / (r - 1.0)
    }

    public static func maxAffordable(base: Double, growth: Double, level: Int, gold: Double) -> Int {
        let first = base * pow(growth, Double(level))
        if gold < first { return 0 }
        let n = Int(floor(log(gold * (growth - 1.0) / first + 1.0) / log(growth)))
        return max(0, min(n, 10_000))
    }

    public static func milestoneMult(_ level: Int) -> Double {
        pow(2.0, Double(level / 25)) * pow(2.0, Double(level / 100))
    }

    public static func heroBaseDps(_ h: HeroDef, level: Int) -> Double {
        level <= 0 ? 0.0 : h.baseDps * Double(level) * milestoneMult(level)
    }

    public static func nextMilestone(_ level: Int) -> Int {
        (level / 25 + 1) * 25
    }

    public static func perkActive(_ level: Int) -> Bool { level >= 10 }

    public static func perkValue(_ p: Perk, level: Int) -> Double {
        guard perkActive(level) else { return 0.0 }
        let t = 1 + level / 25
        switch p {
        case .bossTime: return min(12.0, 2.0 + Double(t - 1))
        case .critChance: return min(0.15, 0.03 + 0.01 * Double(t - 1))
        case .skillPower: return 0.25 + 0.10 * Double(t - 1)
        case .partyDps: return 0.20 + 0.10 * Double(t - 1)
        case .critDamage: return 1.0 + 0.25 * Double(t - 1)
        case .gold: return 0.20 + 0.10 * Double(t - 1)
        case .tapDps: return min(0.08, 0.01 + 0.005 * Double(t - 1))
        case .fewerKills: return min(4.0, Double(1 + level / 50))
        case .bossDamage: return 0.30 + 0.15 * Double(t - 1)
        case .offline: return min(0.4, 0.10 + 0.05 * Double(t - 1))
        }
    }

    public static func perk(_ st: GameState, _ p: Perk) -> Double {
        Heroes.all.filter { $0.perk == p }.reduce(0.0) { $0 + perkValue(p, level: st.heroLevel($1.id)) }
    }

    // MARK: - Gear
    public static func gearBase(_ slot: GearSlot) -> Double {
        switch slot {
        case .weapon: return 0.15
        case .armor: return 0.12
        case .amulet: return 0.12
        case .ring: return 0.20
        }
    }

    public static func itemStat(_ i: GearItem) -> Double {
        gearBase(i.slot) * i.rarity.mult * (1.0 + 0.2 * Double(i.level - 1))
    }

    public static func gear(_ st: GameState, _ slot: GearSlot) -> Double {
        guard let it = st.equippedItem(slot) else { return 0.0 }
        return itemStat(it)
    }

    public static func upgradeCost(_ i: GearItem) -> Int64 {
        Int64(ceil(5.0 * pow(1.3, Double(i.level - 1)) * (1.0 + Double(i.rarity.rawValue) * 0.6)))
    }

    public static func salvageValue(_ i: GearItem) -> Int64 {
        (Int64(2) << i.rarity.rawValue) + Int64(i.level - 1) * 2
    }

    // MARK: - Multipliers
    public static func cmdMult(_ st: GameState) -> Double { 1.0 + 0.04 * Double(st.cmdLevel - 1) }
    public static func shardMult(_ st: GameState) -> Double { 1.0 + 0.1 * Double(st.shardsTotal) }
    public static func skillActive(_ st: GameState, _ id: SkillId) -> Bool { st.time < st.skill(id).activeUntil }
    public static func boostActive(_ st: GameState) -> Bool { st.boostLeft > 0 }

    public static func dpsMultBase(_ st: GameState) -> Double {
        cmdMult(st)
            * shardMult(st)
            * (1.0 + 0.25 * Double(st.talent(.resolve)))
            * pow(1.5, Double(st.talent(.dawnbreaker)))
            * (1.0 + gear(st, .weapon))
            * (1.0 + perk(st, .partyDps))
    }

    public static func buffMult(_ st: GameState) -> Double {
        var m = 1.0
        if skillActive(st, .warcry) { m *= 2.0 + 0.25 * Double(st.skill(.warcry).level - 1) }
        if boostActive(st) { m *= 2.0 }
        return m
    }

    public static func rawDps(_ st: GameState) -> Double {
        Heroes.all.reduce(0.0) { $0 + heroBaseDps($1, level: st.heroLevel($1.id)) }
    }

    public static func idleDps(_ st: GameState) -> Double { rawDps(st) * dpsMultBase(st) }
    public static func dps(_ st: GameState) -> Double { idleDps(st) * buffMult(st) }
    public static func heroDps(_ st: GameState, _ h: HeroDef) -> Double {
        heroBaseDps(h, level: st.heroLevel(h.id)) * dpsMultBase(st) * buffMult(st)
    }

    public static func bossDamageMult(_ st: GameState) -> Double {
        (1.0 + 0.15 * Double(st.talent(.giantsbane)))
            * (1.0 + gear(st, .armor))
            * (1.0 + perk(st, .bossDamage))
            * st.bossBonus
    }

    public static func bossTime(_ st: GameState) -> Double {
        bossTimeBase + perk(st, .bossTime) + 2.0 * Double(st.talent(.patience))
    }

    public static func killsPerStage(_ st: GameState) -> Int {
        max(6, killsPerStageBase - Int(perk(st, .fewerKills)))
    }

    public static func goldMultBase(_ st: GameState) -> Double {
        (1.0 + 0.2 * Double(st.talent(.gilded)))
            * pow(1.5, Double(st.talent(.midasTouch)))
            * (1.0 + gear(st, .amulet))
            * (1.0 + perk(st, .gold))
            * (1.0 + 0.02 * Double(st.cmdLevel - 1))
    }

    public static func goldMult(_ st: GameState) -> Double {
        var m = goldMultBase(st)
        if skillActive(st, .goldrush) { m *= 2.0 + 0.25 * Double(st.skill(.goldrush).level - 1) }
        if boostActive(st) { m *= 2.0 }
        return m
    }

    // MARK: - Tapping
    public static func tapBase(_ level: Int) -> Double {
        Double(level) * pow(2.0, Double(level / 25))
    }

    public static func tapCost(_ level: Int, n: Int = 1) -> Double {
        8.0 * pow(tapGrowth, Double(level - 1)) * (pow(tapGrowth, Double(n)) - 1.0) / (tapGrowth - 1.0)
    }

    public static func tapDpsShare(_ st: GameState) -> Double {
        0.01 + 0.005 * Double(st.talent(.ironFist)) + perk(st, .tapDps)
    }

    public static func tapDamage(_ st: GameState) -> Double {
        (tapBase(st.tapLevel) * cmdMult(st) * shardMult(st) + dps(st) * tapDpsShare(st)) * (1.0 + gear(st, .ring))
    }

    public static func critChance(_ st: GameState) -> Double {
        min(0.9, 0.03 + 0.01 * Double(st.talent(.keenEye)) + perk(st, .critChance) + (skillActive(st, .starfall) ? 0.4 : 0.0))
    }

    public static func critMult(_ st: GameState) -> Double {
        3.0 + perk(st, .critDamage) + (skillActive(st, .starfall) ? 1.0 + 0.1 * Double(st.skill(.starfall).level - 1) : 0.0)
    }

    // MARK: - Commander & Skills
    public static func xpNeed(_ level: Int) -> Double {
        20.0 * pow(1.22, Double(level - 1))
    }

    public static func skillUnlocked(_ st: GameState, _ id: SkillId) -> Bool { st.cmdLevel >= id.unlockLevel }
    public static func skillCooldown(_ st: GameState, _ id: SkillId) -> Double {
        id.cooldown * (1.0 - 0.04 * Double(st.talent(.quicken)))
    }
    public static func skillReadyIn(_ st: GameState, _ id: SkillId) -> Double {
        max(0.0, st.skill(id).readyAt - st.time)
    }
    public static func skillUpgradeCost(_ level: Int) -> Int64 { Int64(10 * level) }
    public static func sunburstDamage(_ st: GameState) -> Double {
        dps(st) * Double(20 + 5 * st.skill(.sunburst).level) * (1.0 + perk(st, .skillPower))
    }
    public static func bladestormRate(_ st: GameState) -> Int { 8 + st.skill(.bladestorm).level }

    // MARK: - Idle / Offline
    public static func farmStage(_ st: GameState) -> Int {
        isBossStage(st.stage) ? max(1, st.stage - 1) : st.stage
    }

    public static func killsPerSecond(_ st: GameState, stage: Int? = nil) -> Double {
        let s = stage ?? farmStage(st)
        let d = idleDps(st)
        guard d > 0 else { return 0.0 }
        return 1.0 / (monsterHp(s) / d + respawnTime)
    }

    public static func idleGoldPerSecond(_ st: GameState) -> Double {
        killsPerSecond(st) * goldPerKill(farmStage(st)) * goldMultBase(st)
    }

    public static func offlineCapSeconds(_ st: GameState) -> Double {
        Double(baseOfflineHours + st.offlineCapUpgrades + st.talent(.longRest)) * 3600.0
    }

    public static func offlineEfficiency(_ st: GameState) -> Double {
        min(1.0, baseOfflineEff + 0.05 * Double(st.talent(.dreamwork)) + perk(st, .offline))
    }

    public static func capUpgradeCost(_ st: GameState) -> Int64 {
        Int64(40 * (st.offlineCapUpgrades + 1))
    }

    public static func offlineReward(_ st: GameState, seconds: Double) -> OfflineReward {
        let capped = min(max(0.0, seconds), offlineCapSeconds(st))
        let eff = offlineEfficiency(st)
        let kps = killsPerSecond(st)
        let fs = farmStage(st)
        return OfflineReward(
            seconds: max(0.0, seconds),
            cappedSeconds: capped,
            gold: kps * goldPerKill(fs) * goldMultBase(st) * capped * eff,
            xp: kps * xpPerKill(fs) * capped * eff,
            kills: Int64(kps * capped * eff)
        )
    }

    public static func applyOffline(_ st0: GameState, reward: OfflineReward, mult: Double) -> GameState {
        var st = st0
        let g = reward.gold * mult
        st.gold += g
        st.stats.goldEarned += g
        st.stats.kills += reward.kills
        var evs: [Ev] = []
        return addXp(st, reward.xp * mult, out: &evs)
    }

    // MARK: - Battle Loop
    public static func spawn(_ st0: GameState) -> GameState {
        var st = st0
        let boss = isBossStage(st.stage)
        let hp = boss ? bossHp(st.stage) : monsterHp(st.stage)
        st.monsterIndex += 1
        st.monsterHp = hp
        st.monsterMaxHp = hp
        st.respawn = 0.0
        st.bossActive = boss
        st.bossTimeLeft = boss ? bossTime(st) + (st.bossBonus > 1.0 ? rallyExtraTime : 0.0) : 0.0
        return st
    }

    public static func tick(_ st0: GameState, dt: Double, out: inout [Ev]) -> GameState {
        var st = st0
        st.time += dt
        st.boostLeft = max(0.0, st.boostLeft - dt)
        st.stats.playSeconds += dt
        if st.monsterHp <= 0 {
            let r = st.respawn - dt
            if r <= 0 { return spawn(st) }
            st.respawn = r
            return st
        }
        if st.bossActive {
            let left = st.bossTimeLeft - dt
            if left <= 0 { return bossFailed(st, out: &out) }
            st.bossTimeLeft = left
        }
        var dmg = dps(st) * dt
        if skillActive(st, .bladestorm) {
            let expectedCrit = 1.0 + critChance(st) * (critMult(st) - 1.0)
            dmg += tapDamage(st) * expectedCrit * Double(bladestormRate(st)) * dt
        }
        return damage(st, amount: dmg, out: &out)
    }

    public static func damage(_ st0: GameState, amount: Double, out: inout [Ev]) -> GameState {
        guard st0.monsterHp > 0 && amount > 0 else { return st0 }
        let a = st0.bossActive ? amount * bossDamageMult(st0) : amount
        let hp = st0.monsterHp - a
        var st = st0
        if hp <= 0 {
            st.monsterHp = 0.0
            return kill(st, out: &out)
        }
        st.monsterHp = hp
        return st
    }

    public static func tap(_ st0: GameState, out: inout [Ev]) -> GameState {
        var st = st0
        st.stats.taps += 1
        guard st.monsterHp > 0 else { return st }
        var r = Rand(seed: st.seed)
        let crit = r.chance(critChance(st))
        let dmg = tapDamage(st) * (crit ? critMult(st) : 1.0)
        out.append(.hit(dmg: st.bossActive ? dmg * bossDamageMult(st) : dmg, crit: crit))
        st.seed = r.seed
        st = progress(st, kind: .tap, n: 1)
        return damage(st, amount: dmg, out: &out)
    }

    private static func kill(_ st0: GameState, out: inout [Ev]) -> GameState {
        var st = st0
        let boss = st.bossActive
        let stage = st.stage
        let gold = (boss ? bossGold(stage) : goldPerKill(stage)) * goldMult(st)
        let type = monsterType(stage: stage, index: st.monsterIndex)
        out.append(.kill(gold: gold, boss: boss, type: type))
        st.gold += gold
        st.respawn = respawnTime
        st.monsterHp = 0.0
        st.stats.kills += 1
        st.stats.goldEarned += gold
        if boss { st.stats.bosses += 1 }
        st = addXp(st, xpPerKill(stage) * (boss ? 5.0 : 1.0), out: &out)
        st = progress(st, kind: .kill, n: 1)
        if boss {
            st = progress(st, kind: .boss, n: 1)
            if st.maxStageEver <= stage {
                let g: Int64 = isRegionBoss(stage) ? 5 : 1
                st.gems += g
                out.append(.gems(g))
            }
            st = bossDrop(st, stage: stage, out: &out)
            st.bossActive = false
            st.bossBonus = 1.0
            st.bossTimeLeft = 0.0
            return advance(st, out: &out)
        }
        let k = st.kills + 1
        if !st.farming && k >= killsPerStage(st) {
            st.kills = 0
            return advance(st, out: &out)
        }
        st.kills = min(k, killsPerStage(st))
        if st.farming && canBeatBoss(st, bossStage: st.stage + 1, margin: 0.7) {
            st.farming = false
            st.stage += 1
            st.kills = 0
        }
        return st
    }

    public static func canBeatBoss(_ st: GameState, bossStage: Int, margin: Double) -> Bool {
        let d = idleDps(st) * bossDamageMult(st)
        return d > 0 && bossHp(bossStage) / d < bossTime(st) * margin
    }

    private static func advance(_ st0: GameState, out: inout [Ev]) -> GameState {
        var st = st0
        let ns = st.stage + 1
        let newRegion = Region.of(stage: ns) != Region.of(stage: st.stage)
        out.append(.stageUp(stage: ns, newRegion: newRegion))
        st.stage = ns
        st.kills = 0
        st.maxStage = max(st.maxStage, ns)
        st.maxStageEver = max(st.maxStageEver, ns)
        st.stats.stagesCleared += 1
        return progress(st, kind: .stages, n: 1)
    }

    private static func bossFailed(_ st0: GameState, out: inout [Ev]) -> GameState {
        var st = st0
        out.append(.bossFailed)
        st.bossActive = false
        st.bossBonus = 1.0
        st.farming = true
        st.stage = max(1, st.stage - 1)
        st.kills = 0
        st.monsterHp = 0.0
        st.respawn = respawnTime
        st.bossTimeLeft = 0.0
        return st
    }

    public static func challengeBoss(_ st0: GameState) -> GameState {
        guard st0.farming else { return st0 }
        var st = st0
        st.farming = false
        st.stage += 1
        st.kills = 0
        st.monsterHp = 0.0
        st.respawn = 0.1
        return st
    }

    public static func rally(_ st0: GameState) -> GameState {
        var st = st0
        st.farming = false
        st.stage = isBossStage(st.stage) ? st.stage : st.stage + 1
        st.kills = 0
        st.monsterHp = 0.0
        st.respawn = 0.1
        st.bossBonus = rallyBonus
        return st
    }

    public static func addXp(_ st0: GameState, _ xp: Double, out: inout [Ev]) -> GameState {
        var st = st0
        var x = st.cmdXp + xp
        var lvl = st.cmdLevel
        while x >= xpNeed(lvl) && lvl < 999 {
            x -= xpNeed(lvl)
            lvl += 1
            out.append(.levelUp(lvl))
        }
        st.cmdXp = x
        st.cmdLevel = lvl
        return st
    }

    // MARK: - Purchases & Skills
    public static func buyHero(_ st0: GameState, id: String, n: Int) -> GameState {
        guard let h = Heroes.byId(id), heroUnlocked(st0, h) else { return st0 }
        let lvl = st0.heroLevel(id)
        let count = n <= 0 ? maxAffordable(base: h.baseCost, growth: heroGrowth, level: lvl, gold: st0.gold) : n
        guard count > 0 else { return st0 }
        let cost = heroCost(h, level: lvl, n: count)
        guard cost <= st0.gold else { return st0 }
        var st = st0
        st.gold -= cost
        st.heroes[id] = lvl + count
        st.stats.heroLevels += Int64(count)
        return progress(st, kind: .heroLevels, n: count)
    }

    public static func buyTap(_ st0: GameState, n: Int) -> GameState {
        let count = n <= 0 ? maxAffordable(base: 8.0, growth: tapGrowth, level: st0.tapLevel - 1, gold: st0.gold) : n
        guard count > 0 else { return st0 }
        let cost = tapCost(st0.tapLevel, n: count)
        guard cost <= st0.gold else { return st0 }
        var st = st0
        st.gold -= cost
        st.tapLevel += count
        return st
    }

    public static func useSkill(_ st0: GameState, id: SkillId, out: inout [Ev]) -> GameState {
        guard skillUnlocked(st0, id), skillReadyIn(st0, id) <= 0 else { return st0 }
        var st = st0
        var sk = st.skill(id)
        sk.readyAt = st.time + skillCooldown(st, id)
        sk.activeUntil = st.time + id.duration
        st.skills[id] = sk
        st.stats.skillsUsed += 1
        st = progress(st, kind: .skill, n: 1)
        if id == .sunburst {
            let d = sunburstDamage(st)
            out.append(.skillUsed(id: id, dmg: d))
            st = damage(st, amount: d, out: &out)
        } else {
            out.append(.skillUsed(id: id, dmg: 0))
        }
        return st
    }

    public static func upgradeSkill(_ st0: GameState, id: SkillId) -> GameState {
        var sk = st0.skill(id)
        let cost = skillUpgradeCost(sk.level)
        guard sk.level < SkillId.maxLevel, st0.gems >= cost, skillUnlocked(st0, id) else { return st0 }
        var st = st0
        st.gems -= cost
        sk.level += 1
        st.skills[id] = sk
        return st
    }

    public static func talentAvailable(_ st: GameState, _ t: TalentId) -> Bool {
        guard let req = t.requires else { return true }
        return st.talent(req) > 0
    }

    public static func buyTalent(_ st0: GameState, _ t: TalentId) -> GameState {
        let l = st0.talent(t)
        guard l < t.maxLevel, talentAvailable(st0, t) else { return st0 }
        let c = t.cost(level: l)
        guard st0.shards >= c else { return st0 }
        var st = st0
        st.shards -= c
        st.talents[t] = l + 1
        return st
    }

    public static func buyCapUpgrade(_ st0: GameState) -> GameState {
        let c = capUpgradeCost(st0)
        guard st0.offlineCapUpgrades < maxCapUpgrades, st0.gems >= c else { return st0 }
        var st = st0
        st.gems -= c
        st.offlineCapUpgrades += 1
        return st
    }

    public static func addBoost(_ st0: GameState) -> GameState {
        var st = st0
        st.boostLeft = min(boostMax, st.boostLeft + boostSeconds)
        return st
    }

    // MARK: - Rekindle
    public static func shardsFor(_ st: GameState, maxStage: Int? = nil) -> Int64 {
        let ms = maxStage ?? st.maxStage
        guard ms >= rekindleMinStage else { return 0 }
        let base = pow(Double(ms - 50) / 12.0, 1.7)
        return max(1, Int64(floor(base * (1.0 + 0.1 * Double(st.talent(.harvest))))))
    }

    public static func startStage(_ st: GameState) -> Int {
        1 + 5 * st.talent(.headStart)
    }

    public static func rekindle(_ st0: GameState) -> GameState {
        let gain = shardsFor(st0)
        guard gain > 0 else { return st0 }
        var st = st0
        let start = startStage(st)
        st.gold = 0
        st.heroes = ["brann": 1]
        st.tapLevel = 1
        st.stage = start
        st.maxStage = start
        st.kills = 0
        st.monsterHp = -1
        st.respawn = 0
        st.bossActive = false
        st.farming = false
        st.bossBonus = 1.0
        st.shards += gain
        st.shardsTotal += gain
        for k in st.skills.keys {
            st.skills[k]?.readyAt = 0
            st.skills[k]?.activeUntil = 0
        }
        st.stats.rekindles += 1
        return spawn(st)
    }

    // MARK: - Gear & Chests
    public static func rollItem(_ st: GameState, r: inout Rand, weights: [Int]) -> GearItem {
        let rarity = Rarity.allCases[r.weighted(weights)]
        let slot = GearSlot.allCases[r.i(GearSlot.allCases.count)]
        return GearItem(id: st.nextItemId, slot: slot, rarity: rarity, level: 1, variant: r.i(4))
    }

    public static func addItem(_ st0: GameState, _ item: GearItem, out: inout [Ev]) -> GameState {
        var st = st0
        st.nextItemId += 1
        st.stats.items += 1
        if st.items.count >= maxItems {
            out.append(.drop(item: item, salvaged: true))
            st.essence += salvageValue(item)
            return st
        }
        out.append(.drop(item: item, salvaged: false))
        st.items.append(item)
        let cur = st.equippedItem(item.slot)
        if cur == nil || itemStat(item) > itemStat(cur!) {
            st.equipped[item.slot] = item.id
        }
        return st
    }

    public static func bossWeights(_ stage: Int) -> [Int] {
        var w = isRegionBoss(stage) ? [20, 35, 28, 12, 4, 1] : [55, 28, 12, 4, 1, 0]
        let shift = min(4, stage / 100)
        for _ in 0..<shift {
            w[0] = max(0, w[0] - 6)
            w[2] += 1; w[3] += 2; w[4] += 2; w[5] += 1
        }
        return w
    }

    private static func bossDrop(_ st0: GameState, stage: Int, out: inout [Ev]) -> GameState {
        var r = Rand(seed: st0.seed)
        let chance = isRegionBoss(stage) ? 1.0 : 0.15 + 0.02 * Double(st0.talent(.lucky))
        var st = st0
        if !r.chance(chance) {
            st.seed = r.seed
            return st
        }
        let item = rollItem(st, r: &r, weights: bossWeights(stage))
        st.seed = r.seed
        return addItem(st, item, out: &out)
    }

    public static func openChest(_ st0: GameState, kind: ChestKind, out: inout [Ev]) -> (GameState, ChestResult) {
        var r = Rand(seed: st0.seed)
        var st = st0
        var items: [GearItem] = []
        let ess0 = st0.essence
        for _ in 0..<kind.items {
            let it0 = rollItem(st, r: &r, weights: kind.weights)
            st.seed = r.seed
            st = addItem(st, it0, out: &out)
            items.append(it0)
        }
        let gold = max(50.0, idleGoldPerSecond(st) * kind.goldSeconds)
        let gems = Int64(kind.gemsMin + r.i(kind.gemsMax - kind.gemsMin + 1))
        st.seed = r.seed
        st.gold += gold
        st.gems += gems
        st.stats.chests += 1
        st.stats.goldEarned += gold
        st = progress(st, kind: .chest, n: 1)
        return (st, ChestResult(kind: kind, items: items, gold: gold, gems: gems, salvagedEssence: st.essence - ess0))
    }

    public static func freeChestInterval(_ st: GameState) -> Int64 {
        Int64(Double(freeChestMs) * (1.0 - 0.1 * Double(st.talent(.chestKeeper))))
    }
    public static func freeChestReady(_ st: GameState, now: Int64) -> Bool { now >= st.nextFreeChestAt }
    public static func claimFreeChest(_ st0: GameState, now: Int64) -> (GameState, ChestResult)? {
        guard freeChestReady(st0, now: now) else { return nil }
        var st = st0
        st.nextFreeChestAt = now + freeChestInterval(st)
        var evs: [Ev] = []
        return openChest(st, kind: .wood, out: &evs)
    }
    public static func adChestReady(_ st: GameState, now: Int64) -> Bool { now >= st.nextAdChestAt }
    public static func claimAdChest(_ st0: GameState, now: Int64) -> (GameState, ChestResult)? {
        guard adChestReady(st0, now: now) else { return nil }
        var st = st0
        st.nextAdChestAt = now + adChestMs
        var evs: [Ev] = []
        return openChest(st, kind: .silver, out: &evs)
    }
    public static func buyGemChest(_ st0: GameState) -> (GameState, ChestResult)? {
        guard st0.gems >= gemChestCost else { return nil }
        var st = st0
        st.gems -= gemChestCost
        var evs: [Ev] = []
        return openChest(st, kind: .gold, out: &evs)
    }

    public static func equip(_ st0: GameState, id: Int64) -> GameState {
        guard let i = st0.item(id) else { return st0 }
        var st = st0
        st.equipped[i.slot] = i.id
        return st
    }

    public static func salvage(_ st0: GameState, id: Int64) -> GameState {
        guard let i = st0.item(id), st0.equipped[i.slot] != id else { return st0 }
        var st = st0
        st.items.removeAll { $0.id == id }
        st.essence += salvageValue(i)
        return st
    }

    public static func salvageAll(_ st0: GameState, maxRarity: Rarity) -> GameState {
        let eq = Set(st0.equipped.values)
        var st = st0
        var gain: Int64 = 0
        st.items.removeAll { item in
            if !eq.contains(item.id) && item.rarity <= maxRarity {
                gain += salvageValue(item)
                return true
            }
            return false
        }
        st.essence += gain
        return st
    }

    public static func upgradeItem(_ st0: GameState, id: Int64) -> GameState {
        guard let idx = st0.items.firstIndex(where: { $0.id == id }) else { return st0 }
        let i = st0.items[idx]
        let c = upgradeCost(i)
        guard i.level < i.rarity.maxLevel, st0.essence >= c else { return st0 }
        var st = st0
        st.essence -= c
        st.items[idx].level += 1
        return st
    }

    // MARK: - Daily Login, Quests, Achievements
    public static func loginAvailable(_ st: GameState, today: Int64) -> Bool { today > st.loginDay }
    public static func loginRewardIndex(_ st: GameState) -> Int { st.loginCount % 7 }

    public static func claimLogin(_ st0: GameState, today: Int64) -> (GameState, ChestResult?) {
        guard loginAvailable(st0, today: today) else { return (st0, nil) }
        let reward = LoginReward.allCases[loginRewardIndex(st0)]
        var st = st0
        st.loginDay = today
        st.loginCount += 1
        st.stats.loginDays += 1
        let ips = max(1.0, idleGoldPerSecond(st))
        var chest: ChestResult? = nil
        var evs: [Ev] = []
        switch reward {
        case .gold10m: st.gold += max(100.0, ips * 600.0)
        case .gems15: st.gems += 15
        case .woodChest: (st, chest) = openChest(st, kind: .wood, out: &evs)
        case .gems25: st.gems += 25
        case .gold30m: st.gold += max(300.0, ips * 1800.0)
        case .silverChest: (st, chest) = openChest(st, kind: .silver, out: &evs)
        case .gems60GoldChest:
            st.gems += 60
            (st, chest) = openChest(st, kind: .gold, out: &evs)
        }
        return (st, chest)
    }

    public static func questsFor(day: Int64) -> [QuestState] {
        var r = Rand(seed: UInt64(bitPattern: day &* 7919 &+ 17))
        var kinds = QuestKind.allCases
        var picked: [QuestKind] = []
        for _ in 0..<3 {
            let idx = r.i(kinds.count)
            picked.append(kinds.remove(at: idx))
        }
        return picked.map { QuestState(kind: $0, target: $0.target) }
    }

    public static func refreshQuests(_ st0: GameState, today: Int64) -> GameState {
        guard today > st0.questDay else { return st0 }
        var st = st0
        st.questDay = today
        st.quests = questsFor(day: today)
        st.questBonusClaimed = false
        return st
    }

    public static func progress(_ st0: GameState, kind: QuestKind, n: Int) -> GameState {
        guard st0.quests.contains(where: { $0.kind == kind && !$0.done }) else { return st0 }
        var st = st0
        for idx in st.quests.indices {
            if st.quests[idx].kind == kind && !st.quests[idx].done {
                st.quests[idx].progress = min(st.quests[idx].target, st.quests[idx].progress + n)
            }
        }
        return st
    }

    public static func claimQuest(_ st0: GameState, index: Int) -> GameState {
        guard st0.quests.indices.contains(index) else { return st0 }
        let q = st0.quests[index]
        guard q.done && !q.claimed else { return st0 }
        var st = st0
        let gold = max(100.0, idleGoldPerSecond(st) * 300.0)
        st.gems += questGems
        st.gold += gold
        st.quests[index].claimed = true
        return st
    }

    public static func questBonusReady(_ st: GameState) -> Bool {
        !st.quests.isEmpty && st.quests.allSatisfy(\.claimed) && !st.questBonusClaimed
    }

    public static func claimQuestBonus(_ st0: GameState) -> (GameState, ChestResult)? {
        guard questBonusReady(st0) else { return nil }
        var st = st0
        st.questBonusClaimed = true
        st.gems += questBonusGems
        var evs: [Ev] = []
        return openChest(st, kind: .wood, out: &evs)
    }

    public static func metric(_ st: GameState, _ m: Metric) -> Double {
        switch m {
        case .maxStage: return Double(st.maxStageEver)
        case .kills: return Double(st.stats.kills)
        case .bosses: return Double(st.stats.bosses)
        case .taps: return Double(st.stats.taps)
        case .gold: return st.stats.goldEarned
        case .rekindles: return Double(st.stats.rekindles)
        case .heroLevels: return Double(st.stats.heroLevels)
        case .chests: return Double(st.stats.chests)
        case .items: return Double(st.stats.items)
        case .commander: return Double(st.cmdLevel)
        case .skills: return Double(st.stats.skillsUsed)
        case .loginDays: return Double(st.stats.loginDays)
        }
    }

    public static func achievementDone(_ st: GameState, _ a: AchievementDef) -> Bool {
        metric(st, a.metric) >= a.target
    }

    public static func claimable(_ st: GameState) -> [AchievementDef] {
        Achievements.all.filter { !st.achievementsClaimed.contains($0.id) && achievementDone(st, $0) }
    }

    public static func claimAchievement(_ st0: GameState, id: String) -> GameState {
        guard let a = Achievements.all.first(where: { $0.id == id }),
              !st0.achievementsClaimed.contains(id),
              achievementDone(st0, a) else { return st0 }
        var st = st0
        st.gems += a.gems
        st.achievementsClaimed.insert(id)
        return st
    }

    public static func newGame(seed: UInt64 = 0x5017A2A) -> GameState {
        spawn(GameState(seed: seed))
    }
}
