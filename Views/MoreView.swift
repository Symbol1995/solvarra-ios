import SwiftUI

public enum MoreSubTab: Int, CaseIterable, Identifiable {
    case quests = 0
    case achievements = 1
    case shop = 2
    case settings = 3

    public var id: Int { rawValue }
    public var titleKey: String {
        switch self {
        case .quests: return "tab_quests"
        case .achievements: return "tab_achievements"
        case .shop: return "tab_shop"
        case .settings: return "tab_settings"
        }
    }
}

public struct MoreView: View {
    @ObservedObject public var vm: GameViewModel
    @Binding public var showRemoveAdsSheet: Bool
    @State private var subTab: MoreSubTab = .quests
    private var st: GameState { vm.state }

    public var body: some View {
        VStack(spacing: 10) {
            // Segmented dark-fantasy bar
            HStack(spacing: 4) {
                ForEach(MoreSubTab.allCases) { tab in
                    Button {
                        subTab = tab
                        Haptics.tap()
                    } label: {
                        Text(L10n.tr(tab.titleKey))
                            .font(SolFont.body(12, weight: .bold))
                            .foregroundStyle(subTab == tab ? Color(hex: 0x261400) : SolPalette.text)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(subTab == tab ? AnyShapeStyle(SolPalette.goldGradient) : AnyShapeStyle(Color.clear))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(SolPalette.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(SolPalette.stroke, lineWidth: 1))
            .padding(.horizontal, 14)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 12) {
                    switch subTab {
                    case .quests: questsSection
                    case .achievements: achievementsSection
                    case .shop: shopSection
                    case .settings: settingsSection
                    }
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 16)
            }
        }
    }

    // MARK: - Quests
    private var questsSection: some View {
        VStack(spacing: 10) {
            ForEach(Array(st.quests.enumerated()), id: \.element.id) { idx, q in
                FantasyCard(borderColor: q.done && !q.claimed ? SolPalette.gold : SolPalette.stroke, padding: 12) {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(L10n.questTitle(q))
                                .font(SolFont.body(14, weight: .bold))
                                .foregroundStyle(.white)
                            ShimmerProgressBar(progress: Double(q.progress) / Double(max(1, q.target)), tint: q.done ? SolPalette.good : SolPalette.gold, height: 8)
                            Text("\(q.progress) / \(q.target)")
                                .font(SolFont.number(11, weight: .semibold))
                                .foregroundStyle(SolPalette.muted)
                        }
                        if q.claimed {
                            Text(L10n.tr("done"))
                                .font(SolFont.body(12, weight: .bold))
                                .foregroundStyle(SolPalette.good)
                        } else {
                            Button {
                                vm.claimQuest(idx)
                            } label: {
                                HStack(spacing: 4) {
                                    CurrencyIcon(kind: .gem, size: 13)
                                    Text("+\(Engine.questGems)")
                                }
                            }
                            .buttonStyle(GoldButtonStyle(enabled: q.done, compact: true))
                            .disabled(!q.done)
                        }
                    }
                }
            }

            // All-3 Bonus Chest
            let bonusReady = Engine.questBonusReady(st)
            FantasyCard(borderColor: bonusReady ? SolPalette.gold : SolPalette.stroke, glowColor: bonusReady ? SolPalette.gold : nil) {
                HStack(spacing: 12) {
                    ChestArtView(kind: .wood, size: 42)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.fmt("quest_bonus", Num.int(Engine.questBonusGems)))
                            .font(SolFont.heading(14))
                            .foregroundStyle(SolPalette.goldLight)
                        Text("+\(Engine.questBonusGems) \(L10n.tr("gems")) + \(L10n.chestName(.wood))")
                            .font(SolFont.body(12))
                            .foregroundStyle(SolPalette.muted)
                    }
                    Spacer()
                    Button { vm.claimQuestBonus() } label: {
                        Text(st.questBonusClaimed ? L10n.tr("done") : L10n.tr("claim"))
                    }
                    .buttonStyle(GoldButtonStyle(enabled: bonusReady, compact: true))
                    .disabled(!bonusReady)
                }
            }

            FantasyCard(borderColor: SolPalette.strokeGold) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "map.fill")
                            .foregroundStyle(SolPalette.gold)
                        Text(L10n.tr("ios_journey_title"))
                            .font(SolFont.heading(15))
                            .foregroundStyle(SolPalette.goldLight)
                        Spacer()
                        Text(L10n.regionName(Region.of(stage: st.stage)))
                            .font(SolFont.body(11, weight: .semibold))
                            .foregroundStyle(SolPalette.muted)
                            .lineLimit(1)
                    }

                    HStack(spacing: 8) {
                        journeyStat(icon: "flag.fill", value: Num.int(st.maxStageEver), label: L10n.tr("ios_journey_stage"), tint: SolPalette.goldLight)
                        journeyStat(icon: "bolt.fill", value: grouped(st.stats.kills), label: L10n.tr("stat_line_kills"), tint: SolPalette.teal)
                        journeyStat(icon: "crown.fill", value: grouped(st.stats.bosses), label: L10n.tr("ios_journey_bosses"), tint: SolPalette.ember)
                    }

                    let completed = Achievements.all.filter { Engine.achievementDone(st, $0) }.count
                    Button {
                        subTab = .achievements
                        Haptics.tap()
                    } label: {
                        VStack(spacing: 8) {
                            HStack {
                                Image(systemName: "trophy.fill")
                                    .foregroundStyle(SolPalette.violet)
                                Text(L10n.tr("tab_achievements"))
                                    .font(SolFont.body(13, weight: .bold))
                                    .foregroundStyle(SolPalette.text)
                                Spacer()
                                Text("\(completed)/\(Achievements.all.count)")
                                    .font(SolFont.number(12, weight: .bold))
                                    .foregroundStyle(SolPalette.violet)
                                Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(SolPalette.muted)
                            }
                            ShimmerProgressBar(progress: Double(completed) / Double(max(1, Achievements.all.count)), tint: SolPalette.violet, height: 6)
                        }
                        .padding(10)
                        .background(SolPalette.bg2.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
                    }
                    .buttonStyle(.plain)
                }
            }

            Button {
                vm.showDailyModal = true
            } label: {
                FantasyCard(padding: 12) {
                    HStack(spacing: 12) {
                        Image(systemName: "calendar")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(SolPalette.teal)
                            .frame(width: 36, height: 36)
                            .background(SolPalette.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(L10n.tr("ios_journey_daily"))
                                .font(SolFont.body(14, weight: .bold))
                                .foregroundStyle(.white)
                            Text(L10n.fmt("ios_journey_login", st.stats.loginDays))
                                .font(SolFont.body(11))
                                .foregroundStyle(SolPalette.muted)
                        }
                        Spacer()
                        Image(systemName: L10n.isRTL ? "chevron.left" : "chevron.right")
                            .foregroundStyle(SolPalette.muted)
                    }
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func grouped(_ value: Int64) -> String {
        value.formatted(.number.locale(Locale(identifier: L10n.activeLanguageCode)))
    }

    private func journeyStat(icon: String, value: String, label: String, tint: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(SolFont.number(17, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(SolFont.body(10, weight: .medium))
                .foregroundStyle(SolPalette.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 9)
        .padding(.horizontal, 3)
        .background(SolPalette.bg2.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Achievements
    private var achievementsSection: some View {
        let sorted = Achievements.all.sorted { a, b in
            let aClaim = !st.achievementsClaimed.contains(a.id) && Engine.achievementDone(st, a)
            let bClaim = !st.achievementsClaimed.contains(b.id) && Engine.achievementDone(st, b)
            if aClaim != bClaim { return aClaim }
            let aDone = st.achievementsClaimed.contains(a.id)
            let bDone = st.achievementsClaimed.contains(b.id)
            if aDone != bDone { return !aDone }
            return a.tier < b.tier
        }
        return VStack(spacing: 9) {
            ForEach(sorted) { a in
                let cur = Engine.metric(st, a.metric)
                let claimed = st.achievementsClaimed.contains(a.id)
                let done = Engine.achievementDone(st, a)
                FantasyCard(borderColor: (done && !claimed) ? SolPalette.gold : SolPalette.stroke, padding: 11) {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.achName(a))
                                .font(SolFont.body(13, weight: .bold))
                                .foregroundStyle(.white)
                            Text(L10n.achDesc(a))
                                .font(SolFont.body(11))
                                .foregroundStyle(SolPalette.muted)
                            ShimmerProgressBar(progress: min(1.0, cur / max(1.0, a.target)), tint: claimed ? SolPalette.good : SolPalette.violet, height: 6)
                        }
                        if claimed {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(SolPalette.good)
                        } else {
                            Button { vm.claimAchievement(a.id) } label: {
                                HStack(spacing: 3) {
                                    CurrencyIcon(kind: .gem, size: 12)
                                    Text("+\(a.gems)")
                                }
                            }
                            .buttonStyle(GoldButtonStyle(enabled: done, compact: true))
                            .disabled(!done)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Shop
    private var shopSection: some View {
        VStack(spacing: 12) {
            // Featured Remove Ads Pro Card
            FantasyCard(borderColor: SolPalette.gold, glowColor: SolPalette.gold) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 22))
                            .foregroundStyle(SolPalette.gold)
                        Text(L10n.tr("ios_remove_ads_title"))
                            .font(SolFont.display(18))
                            .foregroundStyle(SolPalette.goldLight)
                        Spacer()
                        if vm.store.isPro {
                            Text(L10n.tr("ios_remove_ads_owned"))
                                .font(SolFont.body(11, weight: .bold))
                                .foregroundStyle(SolPalette.good)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(SolPalette.good.opacity(0.18), in: Capsule())
                        }
                    }
                    Text(L10n.tr("ios_remove_ads_desc"))
                        .font(SolFont.body(12.5))
                        .foregroundStyle(SolPalette.text.opacity(0.9))

                    if !vm.store.isPro {
                        Button {
                            showRemoveAdsSheet = true
                        } label: {
                            HStack {
                                Text(L10n.tr("ios_remove_ads_title"))
                                Spacer()
                                Text(vm.store.displayPrice)
                                    .font(SolFont.number(15, weight: .heavy))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GoldButtonStyle(enabled: true))
                    }
                }
            }

            // Offline Cap Upgrade
            let capCost = Engine.capUpgradeCost(st)
            let capMaxed = st.offlineCapUpgrades >= Engine.maxCapUpgrades
            FantasyCard {
                HStack(spacing: 12) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 26))
                        .foregroundStyle(SolPalette.violet)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(L10n.tr("shop_cap"))
                            .font(SolFont.heading(14))
                            .foregroundStyle(.white)
                        Text(L10n.fmt("shop_cap_desc", Num.duration(Engine.offlineCapSeconds(st), units: L10n.durationUnits)))
                            .font(SolFont.body(11.5))
                            .foregroundStyle(SolPalette.muted)
                    }
                    Spacer()
                    if capMaxed {
                        Text(L10n.tr("maxed"))
                            .font(SolFont.body(12, weight: .bold))
                            .foregroundStyle(SolPalette.good)
                    } else {
                        Button { vm.buyCapUpgrade() } label: {
                            HStack(spacing: 4) {
                                CurrencyIcon(kind: .gem, size: 13)
                                Text("\(capCost)")
                            }
                        }
                        .buttonStyle(GoldButtonStyle(enabled: st.gems >= capCost, compact: true))
                        .disabled(st.gems < capCost)
                    }
                }
            }
        }
    }

    // MARK: - Settings
    private var settingsSection: some View {
        VStack(spacing: 12) {
            FantasyCard {
                VStack(alignment: .leading, spacing: 12) {
                    // Language picker
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.tr("set_language"))
                            .font(SolFont.heading(13))
                            .foregroundStyle(SolPalette.goldLight)
                        HStack(spacing: 6) {
                            ForEach(AppLang.allCases) { lang in
                                let sel = vm.settings.languageCode == lang.rawValue
                                Button {
                                    vm.setLanguage(lang.rawValue)
                                } label: {
                                    Text(lang.displayName)
                                        .font(SolFont.body(11, weight: .bold))
                                        .foregroundStyle(sel ? Color(hex: 0x261400) : SolPalette.text)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(
                                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                .fill(sel ? AnyShapeStyle(SolPalette.goldGradient) : AnyShapeStyle(SolPalette.bg2))
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Divider().overlay(SolPalette.stroke)

                    Toggle(isOn: Binding(get: { vm.settings.hapticsEnabled }, set: { vm.setHaptics($0) })) {
                        Text(L10n.tr("set_haptics"))
                            .font(SolFont.body(14, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .tint(SolPalette.gold)

                    Toggle(isOn: Binding(get: { vm.settings.scientificNotation }, set: { vm.setScientific($0) })) {
                        Text(L10n.tr("set_sci"))
                            .font(SolFont.body(14, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    .tint(SolPalette.gold)

                    Divider().overlay(SolPalette.stroke)

                    Button {
                        Task {
                            await vm.store.restorePurchases()
                            if let msg = vm.store.statusMessage { vm.showToast(msg) }
                        }
                    } label: {
                        HStack {
                            Image(systemName: "arrow.clockwise.circle.fill")
                                .foregroundStyle(SolPalette.gold)
                            Text(L10n.tr("ios_restore_purchases"))
                                .font(SolFont.body(14, weight: .semibold))
                                .foregroundStyle(.white)
                            Spacer()
                        }
                    }
                    .buttonStyle(.plain)

                    if vm.ads.privacyOptionsRequired {
                        Button {
                            Task { await vm.ads.presentPrivacyOptions() }
                        } label: {
                            HStack {
                                Image(systemName: "hand.raised.fill")
                                    .foregroundStyle(SolPalette.teal)
                                Text(L10n.tr("ios_ad_privacy"))
                                    .font(SolFont.body(14, weight: .semibold))
                                    .foregroundStyle(.white)
                                Spacer()
                            }
                        }
                        .buttonStyle(.plain)
                    }

                    Link(destination: URL(string: "https://symbol1995.github.io/meme-creator-privacy-policy/solvarra/")!) {
                        HStack {
                            Image(systemName: "doc.text.fill")
                                .foregroundStyle(SolPalette.muted)
                            Text(L10n.tr("ios_privacy_policy"))
                                .font(SolFont.body(14, weight: .semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(SolPalette.muted)
                        }
                    }

                    Link(destination: URL(string: "https://symbol1995.github.io/meme-creator-privacy-policy/solvarra/support/")!) {
                        HStack {
                            Image(systemName: "questionmark.circle.fill")
                                .foregroundStyle(SolPalette.muted)
                            Text(L10n.tr("ios_support"))
                                .font(SolFont.body(14, weight: .semibold))
                                .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.caption).foregroundStyle(SolPalette.muted)
                        }
                    }
                }
            }

            // Lifetime Stats
            FantasyCard {
                VStack(alignment: .leading, spacing: 6) {
                    Text(L10n.tr("stats_title"))
                        .font(SolFont.heading(14))
                        .foregroundStyle(SolPalette.goldLight)
                    statRow(L10n.tr("stat_line_best"), Num.int(st.maxStageEver))
                    statRow(L10n.tr("stat_line_kills"), Num.int(st.stats.kills))
                    statRow(L10n.tr("stat_line_bosses"), Num.int(st.stats.bosses))
                    statRow(L10n.tr("stat_line_gold"), Num.format(st.stats.goldEarned, sci: vm.settings.scientificNotation))
                    statRow(L10n.tr("stat_line_rekindles"), Num.int(st.stats.rekindles))
                    statRow(L10n.tr("stat_line_time"), Num.duration(st.stats.playSeconds, units: L10n.durationUnits))
                }
            }
        }
    }

    private func statRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(SolFont.body(12.5)).foregroundStyle(SolPalette.muted)
            Spacer()
            Text(value).font(SolFont.number(13, weight: .bold)).foregroundStyle(.white)
        }
    }
}
