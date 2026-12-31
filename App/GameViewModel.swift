import Combine
import Foundation
import SwiftUI

public enum MainTab: Int, CaseIterable, Identifiable {
    case battle = 0
    case heroes = 1
    case gear = 2
    case rekindle = 3
    case more = 4

    public var id: Int { rawValue }
    public var titleKey: String {
        switch self {
        case .battle: return "nav_battle"
        case .heroes: return "nav_heroes"
        case .gear: return "nav_gear"
        case .rekindle: return "nav_rekindle"
        case .more: return "nav_more"
        }
    }
    public var icon: String {
        switch self {
        case .battle: return "flame.fill"
        case .heroes: return "person.3.fill"
        case .gear: return "shield.lefthalf.filled"
        case .rekindle: return "sun.max.fill"
        case .more: return "scroll.fill"
        }
    }
}

public enum BuyMode: Int, CaseIterable, Identifiable {
    case x1 = 1
    case x10 = 10
    case x100 = 100
    case max = 0

    public var id: Int { rawValue }
    public var label: String {
        switch self {
        case .x1: return "×1"
        case .x10: return "×10"
        case .x100: return "×100"
        case .max: return L10n.tr("buy_max")
        }
    }
}

public struct FloatingText: Identifiable {
    public let id = UUID()
    public let text: String
    public let isCrit: Bool
    public let isGold: Bool
    public let xOffset: CGFloat
    public let createdAt: TimeInterval
}

@MainActor
public final class GameViewModel: ObservableObject {
    @Published public var state: GameState
    @Published public var settings: AppSettings
    @Published public var selectedTab: MainTab = .battle
    @Published public var buyMode: BuyMode = .x1

    // Modals & notifications
    @Published public var offlineReward: OfflineReward?
    @Published public var chestReveal: ChestResult?
    @Published public var showBossFailed: Bool = false
    @Published public var showDailyModal: Bool = false
    @Published public var showRekindleConfirm: Bool = false
    @Published public var inspectedSkill: SkillId?
    @Published public var inspectedItem: GearItem?
    @Published public var toastMessage: String?

    // Visual battle FX
    @Published public var floatingTexts: [FloatingText] = []
    @Published public var slashPulse: Int = 0
    @Published public var monsterHitFlash: Bool = false
    @Published public var bannerNotice: String?

    public let store = StoreManager()
    public let ads = AdService()
    public let screenshotMode: Bool

    private var timer: Timer?
    private var lastTick = Date()
    private var saveAccumulator: Double = 0
    private var toastTask: Task<Void, Never>?

    public init() {
        let args = ProcessInfo.processInfo.arguments
        let isShot = args.contains("--screenshot-mode")
        self.screenshotMode = isShot
        let loadedSettings = StorageService.loadSettings()
        self.settings = loadedSettings
        L10n.overrideCode = loadedSettings.languageCode
        Haptics.enabled = loadedSettings.hapticsEnabled

        if isShot {
            self.ads.forceHidden = true
            self.state = Self.makeScreenshotState()
            if args.contains("--screenshot-de") {
                L10n.overrideCode = "de"
            }
            if args.contains("--show-offline") {
                self.offlineReward = Engine.offlineReward(self.state, seconds: 4 * 3600 + 22 * 60)
            }
            if args.contains("--tab-heroes") { self.selectedTab = .heroes }
            else if args.contains("--tab-gear") { self.selectedTab = .gear }
            else if args.contains("--tab-rekindle") { self.selectedTab = .rekindle }
            else if args.contains("--tab-more") { self.selectedTab = .more }
        } else {
            var st = StorageService.loadState() ?? Engine.newGame()
            if st.monsterHp <= 0 { st = Engine.spawn(st) }
            st = Engine.refreshQuests(st, today: Self.todayDayNumber(nowWall: Self.nowWallMs()))
            self.state = st
        }
    }

    public func start() {
        if !screenshotMode {
            computeOfflineEarnings()
            Task { await store.start() }
            ads.startConsentAndAds()
        }
        startLoop()
    }

    public func onBackground() {
        stopLoop()
        guard !screenshotMode else { return }
        stampClockAndSave()
    }

    public func onForeground() {
        if !screenshotMode {
            computeOfflineEarnings()
        }
        startLoop()
    }

    private func startLoop() {
        stopLoop()
        lastTick = Date()
        timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.step()
            }
        }
    }

    private func stopLoop() {
        timer?.invalidate()
        timer = nil
    }

    private func step() {
        let now = Date()
        let dt = min(0.25, max(0.01, now.timeIntervalSince(lastTick)))
        lastTick = now

        var evs: [Ev] = []
        if screenshotMode {
            // Keep the staged showcase scene stable for store screenshots:
            // no auto-battle kills, stage changes, level-ups or respawn gaps.
            if state.monsterHp <= 0 { state = Engine.spawn(state) }
        } else {
            state = Engine.tick(state, dt: dt, out: &evs)
            handleEvents(evs)
        }

        // Prune expired floating text
        let cutoff = now.timeIntervalSince1970 - 0.85
        if !floatingTexts.isEmpty {
            floatingTexts.removeAll { $0.createdAt < cutoff }
        }

        if !screenshotMode {
            saveAccumulator += dt
            if saveAccumulator >= 5.0 {
                saveAccumulator = 0
                stampClockAndSave()
            }
        }
    }

    private func handleEvents(_ evs: [Ev]) {
        let now = Date().timeIntervalSince1970
        for ev in evs {
            switch ev {
            case .hit(let dmg, let crit):
                appendFloat(Num.format(dmg, sci: settings.scientificNotation) + (crit ? "!" : ""), crit: crit, gold: false, at: now)
                triggerHitFlash()
            case .kill(let gold, let boss, _):
                appendFloat("+" + Num.format(gold, sci: settings.scientificNotation), crit: boss, gold: true, at: now)
                if boss { Haptics.success() }
            case .stageUp(let stage, let newRegion):
                if newRegion {
                    showBanner(L10n.fmt("new_region", L10n.regionName(Region.of(stage: stage))))
                }
            case .bossFailed:
                Haptics.warning()
                showBossFailed = true
            case .levelUp(let lvl):
                Haptics.success()
                showToast(L10n.fmt("level_up", lvl))
            case .skillUsed(_, let dmg):
                if dmg > 0 {
                    appendFloat(Num.format(dmg, sci: settings.scientificNotation) + "!", crit: true, gold: false, at: now)
                    triggerHitFlash()
                }
            default:
                break
            }
        }
    }

    private func appendFloat(_ text: String, crit: Bool, gold: Bool, at now: TimeInterval) {
        if floatingTexts.count > 14 { floatingTexts.removeFirst() }
        let x = CGFloat.random(in: -44...44)
        floatingTexts.append(FloatingText(text: text, isCrit: crit, isGold: gold, xOffset: x, createdAt: now))
    }

    private func triggerHitFlash() {
        monsterHitFlash = true
        slashPulse &+= 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            self?.monsterHitFlash = false
        }
    }

    // MARK: - Actions
    public func tapBattlefield() {
        var evs: [Ev] = []
        state = Engine.tap(state, out: &evs)
        if screenshotMode && state.monsterHp <= 0 {
            state.monsterHp = state.monsterMaxHp * 0.62
        }
        let crit = evs.contains { if case .hit(_, true) = $0 { return true }; return false }
        Haptics.tap(crit: crit)
        handleEvents(evs)
    }

    public func buyHero(_ id: String) {
        let before = state.heroLevel(id)
        state = Engine.buyHero(state, id: id, n: buyMode.rawValue)
        if state.heroLevel(id) > before { Haptics.upgrade() }
    }

    public func buyBestUpgrade() {
        guard let best = bestHeroUpgrade() else { return }
        let before = state.heroLevel(best.hero.id)
        state = Engine.buyHero(state, id: best.hero.id, n: 1)
        if state.heroLevel(best.hero.id) > before { Haptics.upgrade() }
    }

    public func buyTap() {
        let before = state.tapLevel
        state = Engine.buyTap(state, n: buyMode.rawValue)
        if state.tapLevel > before { Haptics.upgrade() }
    }

    public func useSkill(_ id: SkillId) {
        var evs: [Ev] = []
        let next = Engine.useSkill(state, id: id, out: &evs)
        if next != state {
            state = next
            Haptics.skill()
            handleEvents(evs)
        }
    }

    public func upgradeSkill(_ id: SkillId) {
        let next = Engine.upgradeSkill(state, id: id)
        if next != state {
            state = next
            Haptics.upgrade()
        } else {
            showToast(L10n.tr("not_enough_gems"))
        }
    }

    public func challengeBoss() {
        state = Engine.challengeBoss(state)
        Haptics.skill()
    }

    public func rallyBossWithAd() {
        showBossFailed = false
        ads.showRewarded(
            onReward: { [weak self] in
                guard let self else { return }
                self.state = Engine.rally(self.state)
                Haptics.success()
            },
            onUnavailable: { [weak self] in
                self?.showToast(L10n.tr("no_ad"))
            }
        )
    }

    public func activateBoostWithAd() {
        ads.showRewarded(
            onReward: { [weak self] in
                guard let self else { return }
                self.state = Engine.addBoost(self.state)
                Haptics.success()
                self.showToast(L10n.tr("boost_on"))
            },
            onUnavailable: { [weak self] in
                self?.showToast(L10n.tr("no_ad"))
            }
        )
    }

    public func claimFreeChest() {
        let now = effectiveNowMs()
        if let (next, res) = Engine.claimFreeChest(state, now: now) {
            state = next
            chestReveal = res
            Haptics.success()
        }
    }

    public func claimAdChestWithAd() {
        let now = effectiveNowMs()
        guard Engine.adChestReady(state, now: now) else { return }
        ads.showRewarded(
            onReward: { [weak self] in
                guard let self else { return }
                if let (next, res) = Engine.claimAdChest(self.state, now: self.effectiveNowMs()) {
                    self.state = next
                    self.chestReveal = res
                    Haptics.success()
                }
            },
            onUnavailable: { [weak self] in
                self?.showToast(L10n.tr("no_ad"))
            }
        )
    }

    public func buyGemChest() {
        if let (next, res) = Engine.buyGemChest(state) {
            state = next
            chestReveal = res
            Haptics.success()
        } else {
            showToast(L10n.tr("not_enough_gems"))
        }
    }

    public func closeChestReveal() {
        chestReveal = nil
        ads.maybeShowInterstitial(isPro: store.isPro, bossFight: state.bossActive)
    }

    public func equipItem(_ id: Int64) {
        state = Engine.equip(state, id: id)
        Haptics.upgrade()
    }

    public func upgradeItem(_ id: Int64) {
        let next = Engine.upgradeItem(state, id: id)
        if next != state {
            state = next
            Haptics.upgrade()
            if let cur = state.item(id) { inspectedItem = cur }
        }
    }

    public func salvageItem(_ id: Int64) {
        state = Engine.salvage(state, id: id)
        inspectedItem = nil
        Haptics.upgrade()
    }

    public func salvageLowItems() {
        state = Engine.salvageAll(state, maxRarity: .uncommon)
        Haptics.upgrade()
    }

    public func buyTalent(_ t: TalentId) {
        let next = Engine.buyTalent(state, t)
        if next != state {
            state = next
            Haptics.upgrade()
        }
    }

    public func confirmRekindle() {
        showRekindleConfirm = false
        let gain = Engine.shardsFor(state)
        guard gain > 0 else { return }
        state = Engine.rekindle(state)
        Haptics.success()
        showToast(L10n.fmt("rk_done", Num.int(gain)))
        ads.maybeShowInterstitial(isPro: store.isPro, bossFight: false)
    }

    public func claimDailyLogin() {
        let today = Self.todayDayNumber(nowWall: effectiveNowMs())
        let (next, chest) = Engine.claimLogin(state, today: today)
        if next != state {
            state = next
            Haptics.success()
            if let chest {
                showDailyModal = false
                chestReveal = chest
            }
        }
    }

    public func claimQuest(_ idx: Int) {
        let next = Engine.claimQuest(state, index: idx)
        if next != state {
            state = next
            Haptics.success()
        }
    }

    public func claimQuestBonus() {
        if let (next, chest) = Engine.claimQuestBonus(state) {
            state = next
            chestReveal = chest
            Haptics.success()
        }
    }

    public func claimAchievement(_ id: String) {
        let next = Engine.claimAchievement(state, id: id)
        if next != state {
            state = next
            Haptics.success()
        }
    }

    public func buyCapUpgrade() {
        let next = Engine.buyCapUpgrade(state)
        if next != state {
            state = next
            Haptics.upgrade()
        } else {
            showToast(L10n.tr("not_enough_gems"))
        }
    }

    public func collectOffline(doubleWithAd: Bool) {
        guard let reward = offlineReward else { return }
        if doubleWithAd {
            ads.showRewarded(
                onReward: { [weak self] in
                    guard let self else { return }
                    self.state = Engine.applyOffline(self.state, reward: reward, mult: 2.0)
                    self.offlineReward = nil
                    Haptics.success()
                },
                onUnavailable: { [weak self] in
                    self?.showToast(L10n.tr("no_ad"))
                }
            )
        } else {
            state = Engine.applyOffline(state, reward: reward, mult: 1.0)
            offlineReward = nil
            Haptics.success()
        }
    }

    // MARK: - Settings
    public func setLanguage(_ code: String) {
        settings.languageCode = code
        L10n.overrideCode = code
        StorageService.saveSettings(settings)
        objectWillChange.send()
    }

    public func setHaptics(_ on: Bool) {
        settings.hapticsEnabled = on
        Haptics.enabled = on
        StorageService.saveSettings(settings)
    }

    public func setScientific(_ on: Bool) {
        settings.scientificNotation = on
        StorageService.saveSettings(settings)
    }

    // MARK: - Helpers
    public func bestHeroUpgrade() -> (hero: HeroDef, cost: Double, gainDps: Double)? {
        let unlocked = Heroes.all.filter { Engine.heroUnlocked(state, $0) }
        var best: (HeroDef, Double, Double, Double)? = nil
        for h in unlocked {
            let lvl = state.heroLevel(h.id)
            let cost = Engine.heroCost(h, level: lvl, n: 1)
            let gain = (Engine.heroBaseDps(h, level: lvl + 1) - Engine.heroBaseDps(h, level: lvl)) * Engine.dpsMultBase(state) * Engine.buffMult(state)
            let score = gain / max(1.0, cost)
            if cost <= state.gold * 2.5 {
                if best == nil || score > best!.3 {
                    best = (h, cost, gain, score)
                }
            }
        }
        if let b = best { return (b.0, b.1, b.2) }
        if let first = unlocked.last {
            let lvl = state.heroLevel(first.id)
            let cost = Engine.heroCost(first, level: lvl, n: 1)
            let gain = (Engine.heroBaseDps(first, level: lvl + 1) - Engine.heroBaseDps(first, level: lvl)) * Engine.dpsMultBase(state) * Engine.buffMult(state)
            return (first, cost, gain)
        }
        return nil
    }

    public var hasHeroBadge: Bool {
        Heroes.all.contains { Engine.heroUnlocked(state, $0) && Engine.heroCost($0, level: state.heroLevel($0.id), n: 1) <= state.gold }
    }

    public var hasGearBadge: Bool {
        Engine.freeChestReady(state, now: effectiveNowMs())
    }

    public var hasRekindleBadge: Bool {
        Engine.shardsFor(state) > 0 || TalentId.allCases.contains { t in
            let l = state.talent(t)
            return l < t.maxLevel && Engine.talentAvailable(state, t) && state.shards >= t.cost(level: l)
        }
    }

    public var hasMoreBadge: Bool {
        let today = Self.todayDayNumber(nowWall: effectiveNowMs())
        return Engine.loginAvailable(state, today: today)
            || state.quests.contains { $0.done && !$0.claimed }
            || Engine.questBonusReady(state)
            || !Engine.claimable(state).isEmpty
    }

    public func effectiveNowMs() -> Int64 {
        ClockGuard.effectiveNow(clock: state.clock, nowWall: Self.nowWallMs())
    }

    public static func nowWallMs() -> Int64 {
        Int64(Date().timeIntervalSince1970 * 1000.0)
    }

    public static func nowRealtimeMs() -> Int64 {
        Int64(ProcessInfo.processInfo.systemUptime * 1000.0)
    }

    public static func todayDayNumber(nowWall: Int64) -> Int64 {
        let tzOffsetMs = Int64(TimeZone.current.secondsFromGMT()) * 1000
        return (nowWall + tzOffsetMs) / 86_400_000
    }

    private func computeOfflineEarnings() {
        let nowWall = Self.nowWallMs()
        let nowRT = Self.nowRealtimeMs()
        let res = ClockGuard.elapsed(prev: state.clock, nowWall: nowWall, nowRealtime: nowRT)
        state.clock = res.clock
        state = Engine.refreshQuests(state, today: Self.todayDayNumber(nowWall: ClockGuard.effectiveNow(clock: state.clock, nowWall: nowWall)))
        let secs = Double(res.offlineMs) / 1000.0
        let reward = Engine.offlineReward(state, seconds: secs)
        if reward.worthShowing {
            offlineReward = reward
        }
    }

    private func stampClockAndSave() {
        let nowWall = Self.nowWallMs()
        let nowRT = Self.nowRealtimeMs()
        state.clock = ClockState(wall: nowWall, realtime: nowRT, maxWall: max(state.clock.maxWall, nowWall))
        StorageService.saveState(state)
    }

    public func showToast(_ msg: String) {
        guard !screenshotMode else { return }
        toastMessage = msg
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            guard !Task.isCancelled else { return }
            self?.toastMessage = nil
        }
    }

    public func showBanner(_ msg: String) {
        guard !screenshotMode else { return }
        bannerNotice = msg
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak self] in
            if self?.bannerNotice == msg { self?.bannerNotice = nil }
        }
    }

    /// Rich mid-game showcase state for genuine simulator screenshots (Stage 57 Brass Dunes).
    public static func makeScreenshotState() -> GameState {
        var st = Engine.newGame(seed: 0x5017A2A)
        st.stage = 57
        st.maxStage = 57
        st.maxStageEver = 57
        st.kills = 7
        st.gold = 1.18e9
        st.gems = 236
        st.shards = 31
        st.shardsTotal = 42
        st.essence = 185
        st.cmdLevel = 10
        st.cmdXp = 74
        st.tapLevel = 74
        st.boostLeft = 412
        st.heroes = [
            "brann": 182, "lyra": 158, "orrin": 134, "sefa": 112,
            "vex": 88, "tamsin": 62, "rook": 34, "ysolde": 0
        ]
        st.talents = [
            .resolve: 6, .ironFist: 3, .keenEye: 4,
            .gilded: 5, .lucky: 2,
            .longRest: 2, .dreamwork: 2
        ]
        st.skills = [
            .sunburst: SkillState(level: 3, readyAt: 0, activeUntil: 0),
            .warcry: SkillState(level: 2, readyAt: 85, activeUntil: 0),
            .goldrush: SkillState(level: 2, readyAt: 64, activeUntil: 0),
            .bladestorm: SkillState(level: 1, readyAt: 0, activeUntil: 0),
        ]
        let items: [GearItem] = [
            GearItem(id: 1, slot: .weapon, rarity: .legendary, level: 9, variant: 1),
            GearItem(id: 2, slot: .armor, rarity: .epic, level: 7, variant: 2),
            GearItem(id: 3, slot: .amulet, rarity: .epic, level: 6, variant: 0),
            GearItem(id: 4, slot: .ring, rarity: .rare, level: 8, variant: 3),
            GearItem(id: 5, slot: .weapon, rarity: .rare, level: 4, variant: 0),
            GearItem(id: 6, slot: .armor, rarity: .uncommon, level: 2, variant: 1),
            GearItem(id: 7, slot: .amulet, rarity: .rare, level: 3, variant: 1),
            GearItem(id: 8, slot: .ring, rarity: .uncommon, level: 3, variant: 2),
        ]
        st.items = items
        st.equipped = [.weapon: 1, .armor: 2, .amulet: 3, .ring: 4]
        st.nextItemId = 9
        st.quests = [
            QuestState(kind: .kill, target: 200, progress: 200, claimed: false),
            QuestState(kind: .tap, target: 400, progress: 285, claimed: false),
            QuestState(kind: .boss, target: 6, progress: 4, claimed: false),
        ]
        st.stats = Stats(kills: 4_820, bosses: 142, taps: 12_450, goldEarned: 9.4e10, rekindles: 2, heroLevels: 770, chests: 19, items: 32, skillsUsed: 64, loginDays: 5, playSeconds: 18_420, stagesCleared: 185)
        st = Engine.spawn(st)
        st.monsterHp = st.monsterMaxHp * 0.62
        return st
    }
}
