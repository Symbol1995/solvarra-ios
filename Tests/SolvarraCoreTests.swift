import XCTest
@testable import Solvarra

final class SolvarraCoreTests: XCTestCase {
    func testNumberFormattingWesternDigitsAndTiers() {
        XCTAssertEqual(Num.format(0), "0")
        XCTAssertEqual(Num.format(999), "999")
        XCTAssertEqual(Num.format(1_000), "1.00K")
        XCTAssertEqual(Num.format(1_550_000), "1.55M")
        XCTAssertEqual(Num.format(1e15), "1.00aa")
        XCTAssertEqual(Num.format(1e18), "1.00ab")
        XCTAssertEqual(Num.format(1.23e15, sci: true), "1.23e15")
    }

    func testDeterministicPRNG() {
        var a = Rand(seed: 0x5017A2A)
        var b = Rand(seed: 0x5017A2A)
        for _ in 0..<20 {
            XCTAssertEqual(a.nextUInt64(), b.nextUInt64())
        }
    }

    func testBattleLoopKillsAndAdvancesStage() {
        var st = Engine.newGame(seed: 42)
        var evs: [Ev] = []
        for _ in 0..<200 {
            st = Engine.tick(st, dt: 0.5, out: &evs)
        }
        XCTAssertGreaterThan(st.stats.kills, 0)
        XCTAssertGreaterThan(st.gold, 0)
        XCTAssertGreaterThanOrEqual(st.maxStageEver, 2)
    }

    func testHeroPurchaseAndMilestones() {
        var st = Engine.newGame()
        st.gold = 10_000
        st = Engine.buyHero(st, id: "brann", n: 25)
        XCTAssertEqual(st.heroLevel("brann"), 26)
        XCTAssertEqual(Engine.milestoneMult(25), 2.0)
        XCTAssertTrue(Engine.perkActive(26))
    }

    func testRekindleGrantsSunshardsAndResetsStage() {
        var st = Engine.newGame()
        st.maxStage = 90
        st.maxStageEver = 90
        let expected = Engine.shardsFor(st)
        XCTAssertGreaterThan(expected, 0)
        st = Engine.rekindle(st)
        XCTAssertEqual(st.shards, expected)
        XCTAssertEqual(st.shardsTotal, expected)
        XCTAssertEqual(st.stage, 1)
        XCTAssertEqual(st.stats.rekindles, 1)
    }

    func testGearChestEquipUpgradeSalvage() {
        var st = Engine.newGame()
        var evs: [Ev] = []
        let (next, res) = Engine.openChest(st, kind: .gold, out: &evs)
        XCTAssertEqual(res.items.count, 3)
        XCTAssertGreaterThan(next.gold, 0)
        var s2 = next
        s2.essence = 500
        if let first = s2.items.first {
            let lvl0 = first.level
            s2 = Engine.upgradeItem(s2, id: first.id)
            XCTAssertEqual(s2.item(first.id)?.level, lvl0 + 1)
        }
    }

    func testClockGuardPreventsBackwardExploit() {
        let prev = ClockState(wall: 1_000_000, realtime: 500_000, maxWall: 2_000_000)
        let res = ClockGuard.elapsed(prev: prev, nowWall: 1_500_000, nowRealtime: 600_000)
        XCTAssertEqual(res.offlineMs, 0)
        XCTAssertEqual(res.clock.maxWall, 2_000_000)
    }

    func testAdGateAndPacing() {
        #if DEBUG
        XCTAssertTrue(AdConfig.isTestMode)
        XCTAssertEqual(AdConfig.bannerUnitID, "ca-app-pub-3940256099942544/2435281174")
        XCTAssertEqual(AdConfig.interstitialUnitID, "ca-app-pub-3940256099942544/4411468910")
        XCTAssertEqual(AdConfig.rewardedUnitID, "ca-app-pub-3940256099942544/1712485313")
        #endif
        XCTAssertFalse(AdGate.showAds(isPro: true, forceHidden: false, mayRequestAds: true, sdkReady: true))
        XCTAssertTrue(AdGate.showAds(isPro: false, forceHidden: false, mayRequestAds: true, sdkReady: true))
        XCTAssertTrue(AdGate.rewardedAllowed(forceHidden: false, mayRequestAds: true, sdkReady: true))

        var p = AdPacing()
        p.onBreak(); p.onBreak(); p.onBreak()
        XCTAssertFalse(p.shouldShow(nowMs: 60_000, sessionStartMs: 0, bossFight: false))
        XCTAssertTrue(p.shouldShow(nowMs: 240_000, sessionStartMs: 0, bossFight: false))
        XCTAssertFalse(p.shouldShow(nowMs: 240_000, sessionStartMs: 0, bossFight: true))
    }

    @MainActor
    func testOfflineRewardCalculation() {
        let st = GameViewModel.makeScreenshotState()
        let r = Engine.offlineReward(st, seconds: 3600)
        XCTAssertTrue(r.worthShowing)
        XCTAssertGreaterThan(r.gold, 0)
        XCTAssertGreaterThan(r.kills, 0)
    }

    func testLocalizedFormattingPreservesPercentSigns() {
        let previous = L10n.overrideCode
        defer { L10n.overrideCode = previous }
        for lang in ["en", "de", "ar"] {
            L10n.overrideCode = lang
            let text = L10n.fmt("ios_rekindle_confirm_body", "3", "30")
            XCTAssertTrue(text.contains("+30%"), text)
            XCTAssertFalse(text.contains("%%"), text)
            XCTAssertFalse(text.contains("$@"), text)

            guard let path = Bundle.main.path(forResource: lang, ofType: "lproj"),
                  let url = Bundle(path: path)?.url(forResource: "Localizable", withExtension: "strings"),
                  let dict = NSDictionary(contentsOf: url) as? [String: String] else {
                XCTFail("Missing localization: \(lang)")
                continue
            }
            for key in dict.keys {
                let rendered = L10n.fmt(key, "11", "22", "33", "44")
                XCTAssertFalse(rendered.isEmpty && !(dict[key] ?? "").isEmpty, key)
            }
        }
        XCTAssertEqual(L10n.render("+%1$@ Sunshards (+%2$@% damage)", values: ["3", "30"]), "+3 Sunshards (+30% damage)")
        XCTAssertEqual(L10n.render("%2$@ / %1$@: 5%%", values: ["%2$@", "B"]), "B / %2$@: 5%")
    }
}
