import SwiftUI

public struct BattleView: View {
    @ObservedObject public var vm: GameViewModel

    private var st: GameState { vm.state }
    private var region: Region { Region.of(stage: st.stage) }
    private var monsterType: MonsterType { Engine.monsterType(stage: st.stage, index: st.monsterIndex) }
    private var activeHeroes: [HeroDef] {
        Array(Heroes.all.filter { st.heroLevel($0.id) > 0 }.prefix(6))
    }

    public var body: some View {
        GeometryReader { geo in
            let showParty = geo.size.height >= 620
            let arenaHeight = max(274, min(480, geo.size.height - (showParty ? 370 : 288)))
            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    arenaCard(height: arenaHeight)
                    skillsRow
                    quickActionsRow
                    bestUpgradeCard
                    if showParty {
                        partyStrip
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
            }
        }
    }

    private var partyStrip: some View {
        Button {
            vm.selectedTab = .heroes
        } label: {
            FantasyCard(padding: 8) {
                HStack(spacing: 4) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.tr("nav_heroes"))
                            .font(SolFont.heading(11))
                            .foregroundStyle(SolPalette.goldLight)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                        HStack(spacing: 3) {
                            let count = Heroes.all.filter { st.heroLevel($0.id) > 0 }.count
                            Text("\(count)/\(Heroes.all.count)")
                                .font(SolFont.number(11, weight: .bold))
                            Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                                .font(.system(size: 9, weight: .bold))
                        }
                        .foregroundStyle(SolPalette.muted)
                    }
                    .frame(width: 52, alignment: .leading)

                    ForEach(activeHeroes) { h in
                        VStack(spacing: 1) {
                            HeroSpriteView(look: h.look, size: 36)
                            Text("Lv \(st.heroLevel(h.id))")
                                .font(SolFont.number(10, weight: .semibold))
                                .foregroundStyle(SolPalette.text)
                                .lineLimit(1)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.tr("nav_heroes"))
    }

    // MARK: - Battle Arena
    private func arenaCard(height: CGFloat) -> some View {
        let large = height >= 325
        let hpFrac = st.monsterMaxHp > 0 ? max(0, min(1, st.monsterHp / st.monsterMaxHp)) : 0
        let killsReq = Engine.killsPerStage(st)

        return ZStack {
            RegionBackdropView(region: region, bossActive: st.bossActive)

            VStack(spacing: 0) {
                // Top arena HUD: Region + Stage on left, Monster HP on right
                HStack(alignment: .top, spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(L10n.regionName(region).uppercased())
                                .font(SolFont.heading(11))
                                .tracking(1.0)
                                .foregroundStyle(SolPalette.goldLight)
                            if Region.cycle(stage: st.stage) > 1 {
                                Text(L10n.fmt("cycle_n", Region.cycle(stage: st.stage)))
                                    .font(SolFont.body(10, weight: .bold))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(SolPalette.violet.opacity(0.45), in: Capsule())
                                    .foregroundStyle(.white)
                            }
                        }

                        Text(L10n.fmt("stage_n", st.stage))
                            .font(SolFont.display(22))
                            .foregroundStyle(.white)
                            .shadow(color: .black.opacity(0.7), radius: 4, y: 2)

                        if st.bossActive {
                            HStack(spacing: 5) {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(SolPalette.gold)
                                Text(Engine.isRegionBoss(st.stage) ? L10n.tr("ios_region_boss") : L10n.tr("ios_boss_fight"))
                                    .font(SolFont.body(11, weight: .heavy))
                                    .foregroundStyle(SolPalette.goldLight)
                                Text(Num.clock(st.bossTimeLeft))
                                    .font(SolFont.number(12, weight: .heavy))
                                    .foregroundStyle(st.bossTimeLeft < 8 ? SolPalette.bad : .white)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.black.opacity(0.55), in: Capsule())
                        } else if st.farming {
                            Button {
                                vm.challengeBoss()
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "bolt.shield.fill")
                                        .font(.system(size: 11))
                                    Text(L10n.tr("ios_fight_boss"))
                                }
                            }
                            .buttonStyle(GoldButtonStyle(enabled: true, compact: true))
                        } else {
                            // Stage kill pips
                            HStack(spacing: 3) {
                                ForEach(0..<killsReq, id: \.self) { i in
                                    Capsule()
                                        .fill(i < st.kills ? SolPalette.gold : Color.white.opacity(0.25))
                                        .frame(width: 11, height: 4)
                                }
                            }
                        }

                        Text(L10n.tr("party_dps") + " " + Num.format(Engine.dps(st), sci: vm.settings.scientificNotation))
                            .font(SolFont.number(11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.88))
                            .shadow(color: .black.opacity(0.8), radius: 2)
                    }

                    Spacer(minLength: 4)

                    // Monster HP panel
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 4) {
                            if st.bossActive {
                                Image(systemName: "crown.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(SolPalette.gold)
                            }
                            Text(monsterTitle)
                                .font(SolFont.body(13, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        ShimmerProgressBar(
                            progress: hpFrac,
                            tint: st.bossActive ? SolPalette.ember : SolPalette.good,
                            height: 10
                        )
                        HStack {
                            Text(Num.format(max(0, st.monsterHp), sci: vm.settings.scientificNotation))
                                .font(SolFont.number(11, weight: .bold))
                                .foregroundStyle(.white.opacity(0.9))
                            Spacer()
                            Text(Num.format(st.monsterMaxHp, sci: vm.settings.scientificNotation))
                                .font(SolFont.number(10, weight: .medium))
                                .foregroundStyle(.white.opacity(0.65))
                        }
                    }
                    .padding(10)
                    .frame(width: 158)
                    .background(Color.black.opacity(0.45), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(st.bossActive ? SolPalette.ember.opacity(0.75) : Color.white.opacity(0.16), lineWidth: 1)
                    )
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)

                Spacer(minLength: 8)

                // Combat Stage: Heroes left, Monster right + floating FX
                HStack(alignment: .bottom, spacing: 0) {
                    // Party formation (2 rows of up to 3 heroes)
                    ZStack(alignment: .bottomLeading) {
                        let backRow = Array(activeHeroes.dropFirst(3))
                        let frontRow = Array(activeHeroes.prefix(3))
                        HStack(spacing: -14) {
                            ForEach(backRow) { h in
                                HeroSpriteView(look: h.look, size: large ? 58 : 50, lunge: vm.monsterHitFlash)
                            }
                        }
                        .offset(x: 10, y: -22)

                        HStack(spacing: -10) {
                            ForEach(frontRow) { h in
                                HeroSpriteView(look: h.look, size: large ? 68 : 58, lunge: vm.monsterHitFlash)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 8)

                    // Monster & Floating Damage Numbers
                    ZStack {
                        if st.monsterHp > 0 {
                            MonsterSpriteView(
                                type: monsterType,
                                isBoss: st.bossActive,
                                hitFlash: vm.monsterHitFlash,
                                size: large ? (st.bossActive ? 136 : 126) : (st.bossActive ? 124 : 104)
                            )
                        }

                        // Slash arc flash on tap
                        if vm.monsterHitFlash {
                            Path { p in
                                p.move(to: CGPoint(x: 14, y: 82))
                                p.addQuadCurve(to: CGPoint(x: 96, y: 18), control: CGPoint(x: 42, y: 24))
                            }
                            .stroke(
                                LinearGradient(colors: [.clear, .white, SolPalette.goldLight], startPoint: .bottomLeading, endPoint: .topTrailing),
                                style: StrokeStyle(lineWidth: 4, lineCap: .round)
                            )
                            .frame(width: 110, height: 100)
                        }

                        // Floating damage / gold popups
                        ForEach(vm.floatingTexts) { ft in
                            Text(ft.text)
                                .font(SolFont.number(ft.isCrit ? 22 : (ft.isGold ? 15 : 16), weight: .heavy))
                                .foregroundStyle(ft.isGold ? SolPalette.goldLight : (ft.isCrit ? SolPalette.ember : .white))
                                .shadow(color: .black.opacity(0.85), radius: 3, y: 1)
                                .offset(x: ft.xOffset, y: ft.isCrit ? -44 : (ft.isGold ? -58 : -24))
                                .transition(.asymmetric(insertion: .scale.combined(with: .opacity), removal: .opacity))
                        }
                    }
                    .frame(width: large ? 144 : 136, height: large ? 144 : 128)
                    .padding(.trailing, 8)
                }
                .padding(.bottom, 8)

                // Bottom arena strip: boost badge or tap hint
                HStack {
                    if st.boostLeft > 0 {
                        HStack(spacing: 5) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(SolPalette.gold)
                            Text(L10n.fmt("boost_left", Num.duration(st.boostLeft, units: L10n.durationUnits)))
                                .font(SolFont.number(11, weight: .bold))
                                .foregroundStyle(SolPalette.goldLight)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.black.opacity(0.55), in: Capsule())
                        .overlay(Capsule().strokeBorder(SolPalette.gold.opacity(0.5), lineWidth: 1))
                    } else {
                        Text(L10n.tr("ios_tap_to_strike"))
                            .font(SolFont.body(11, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.black.opacity(0.35), in: Capsule())
                    }
                    Spacer()
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }
        }
        .frame(height: height)
        .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [SolPalette.goldLight.opacity(0.55), SolPalette.stroke, SolPalette.goldDeep.opacity(0.4)],
                        startPoint: .topLeading, endPoint: .bottomTrailing
                    ),
                    lineWidth: 1.5
                )
        )
        .shadow(color: Color.black.opacity(0.5), radius: 14, y: 6)
        .contentShape(Rectangle())
        .onTapGesture {
            vm.tapBattlefield()
        }
        .accessibilityIdentifier("battle_arena")
    }

    private var monsterTitle: String {
        if Engine.isRegionBoss(st.stage) {
            return L10n.regionBossName(region)
        }
        let base = L10n.monsterName(monsterType)
        return st.bossActive ? L10n.fmt("champion_fmt", base) : base
    }

    // MARK: - Active Skills Row
    private var skillsRow: some View {
        HStack(spacing: 8) {
            ForEach(SkillId.allCases) { id in
                skillButton(id)
            }
        }
    }

    private func skillButton(_ id: SkillId) -> some View {
        let unlocked = Engine.skillUnlocked(st, id)
        let readyIn = Engine.skillReadyIn(st, id)
        let active = Engine.skillActive(st, id)
        let totalCd = max(1.0, Engine.skillCooldown(st, id))
        let ready = unlocked && readyIn <= 0

        return Button {
            if ready {
                vm.useSkill(id)
            } else {
                vm.inspectedSkill = id
            }
        } label: {
            VStack(spacing: 5) {
                ZStack {
                    Circle()
                        .fill(active ? SolPalette.gold.opacity(0.28) : SolPalette.panel)
                        .frame(width: 56, height: 56)

                    if unlocked && readyIn > 0 {
                        Circle()
                            .trim(from: 0, to: CGFloat(1.0 - readyIn / totalCd))
                            .stroke(SolPalette.gold, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                            .frame(width: 56, height: 56)
                    } else {
                        Circle()
                            .strokeBorder(ready ? SolPalette.gold : SolPalette.stroke, lineWidth: ready ? 2.2 : 1.2)
                            .frame(width: 56, height: 56)
                    }

                    if !unlocked {
                        VStack(spacing: 1) {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(SolPalette.muted)
                            Text("Lv \(id.unlockLevel)")
                                .font(SolFont.number(10, weight: .bold))
                                .foregroundStyle(SolPalette.muted)
                        }
                    } else if readyIn > 0 {
                        Text(Num.int(Int(ceil(readyIn))))
                            .font(SolFont.number(15, weight: .heavy))
                            .foregroundStyle(.white)
                    } else {
                        Image(systemName: skillSymbol(id))
                            .font(.system(size: 22, weight: .bold))
                            .foregroundStyle(active ? SolPalette.goldLight : SolPalette.gold)
                            .shadow(color: SolPalette.gold.opacity(0.6), radius: 6)
                    }
                }
                .shadow(color: ready ? SolPalette.gold.opacity(0.28) : .clear, radius: 6)

                Text(L10n.skillName(id))
                    .font(SolFont.body(10, weight: .semibold))
                    .foregroundStyle(unlocked ? SolPalette.text : SolPalette.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
        .simultaneousGesture(LongPressGesture(minimumDuration: 0.4).onEnded { _ in
            vm.inspectedSkill = id
        })
    }

    private func skillSymbol(_ id: SkillId) -> String {
        switch id {
        case .sunburst: return "sun.max.fill"
        case .warcry: return "megaphone.fill"
        case .goldrush: return "sparkles"
        case .bladestorm: return "wind"
        case .starfall: return "star.fill"
        }
    }

    // MARK: - Quick Actions (Free Chest, ×2 Boost, Daily Login)
    private var quickActionsRow: some View {
        let now = vm.effectiveNowMs()
        let chestReady = Engine.freeChestReady(st, now: now)
        let chestWait = max(0.0, Double(st.nextFreeChestAt - now) / 1000.0)
        let today = GameViewModel.todayDayNumber(nowWall: now)
        let dailyReady = Engine.loginAvailable(st, today: today)

        return HStack(spacing: 8) {
            // Free Chest
            Button {
                if chestReady { vm.claimFreeChest() } else { vm.selectedTab = .gear }
            } label: {
                FantasyCard(borderColor: chestReady ? SolPalette.gold : SolPalette.stroke, glowColor: chestReady ? SolPalette.gold : nil, padding: 10, cornerRadius: 14) {
                    VStack(spacing: 4) {
                        ChestArtView(kind: .wood, size: 32)
                        Text(L10n.tr("free_chest"))
                            .font(SolFont.body(11, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(chestReady ? L10n.tr("ready") : Num.duration(chestWait, units: L10n.durationUnits))
                            .font(SolFont.number(10, weight: .bold))
                            .foregroundStyle(chestReady ? SolPalette.goldLight : SolPalette.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.plain)

            // ×2 Rewarded Boost
            Button {
                vm.activateBoostWithAd()
            } label: {
                FantasyCard(borderColor: st.boostLeft > 0 ? SolPalette.teal : SolPalette.stroke, padding: 10, cornerRadius: 14) {
                    VStack(spacing: 4) {
                        Image(systemName: "bolt.circle.fill")
                            .font(.system(size: 28))
                            .foregroundStyle(st.boostLeft > 0 ? SolPalette.teal : SolPalette.ember)
                            .frame(height: 32)
                        Text(L10n.tr("boost"))
                            .font(SolFont.body(11, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(st.boostLeft > 0 ? Num.duration(st.boostLeft, units: L10n.durationUnits) : L10n.tr("watch_ad"))
                            .font(SolFont.number(10, weight: .bold))
                            .foregroundStyle(st.boostLeft > 0 ? SolPalette.teal : SolPalette.goldLight)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.plain)

            // Daily Login
            Button {
                vm.showDailyModal = true
            } label: {
                FantasyCard(borderColor: dailyReady ? SolPalette.gold : SolPalette.stroke, glowColor: dailyReady ? SolPalette.gold : nil, padding: 10, cornerRadius: 14) {
                    VStack(spacing: 4) {
                        Image(systemName: "calendar.badge.checkmark")
                            .font(.system(size: 26))
                            .foregroundStyle(dailyReady ? SolPalette.gold : SolPalette.violet)
                            .frame(height: 32)
                        Text(L10n.tr("daily"))
                            .font(SolFont.body(11, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(dailyReady ? L10n.tr("ready") : L10n.fmt("daily_day", (st.loginCount % 7) + 1))
                            .font(SolFont.number(10, weight: .bold))
                            .foregroundStyle(dailyReady ? SolPalette.goldLight : SolPalette.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Best Upgrade Quick Card
    @ViewBuilder
    private var bestUpgradeCard: some View {
        if let best = vm.bestHeroUpgrade() {
            let lvl = st.heroLevel(best.hero.id)
            let canBuy = st.gold >= best.cost
            FantasyCard(borderColor: canBuy ? SolPalette.gold.opacity(0.75) : SolPalette.stroke, glowColor: canBuy ? SolPalette.gold : nil, padding: 12) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(SolPalette.bg2)
                            .frame(width: 52, height: 52)
                        HeroSpriteView(look: best.hero.look, size: 46)
                    }
                    .overlay(Circle().strokeBorder(SolPalette.gold.opacity(0.55), lineWidth: 1.2))

                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.tr("ios_best_upgrade").uppercased())
                            .font(SolFont.body(10, weight: .heavy))
                            .tracking(0.8)
                            .foregroundStyle(SolPalette.teal)
                        Text("\(L10n.heroName(best.hero.id)) · Lv \(lvl) → \(lvl + 1)")
                            .font(SolFont.body(14, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text("+\(Num.format(best.gainDps, sci: vm.settings.scientificNotation)) DPS")
                            .font(SolFont.number(12, weight: .semibold))
                            .foregroundStyle(SolPalette.muted)
                    }

                    Spacer(minLength: 4)

                    Button {
                        vm.buyBestUpgrade()
                    } label: {
                        HStack(spacing: 5) {
                            CurrencyIcon(kind: .gold, size: 15)
                            Text(Num.format(best.cost, sci: vm.settings.scientificNotation))
                                .font(SolFont.number(13, weight: .heavy))
                        }
                    }
                    .buttonStyle(GoldButtonStyle(enabled: canBuy, compact: true))
                    .disabled(!canBuy)
                }
            }
        }
    }
}
