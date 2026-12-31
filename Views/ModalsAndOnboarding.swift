import SwiftUI

// MARK: - 3-Screen Dark-Fantasy Onboarding
public struct OnboardingView: View {
    @ObservedObject public var vm: GameViewModel
    @State private var page = 0

    public var body: some View {
        ZStack {
            SolPalette.bgGradient.ignoresSafeArea()
            VStack(spacing: 20) {
                HStack {
                    Spacer()
                    // Quick language switcher pills
                    HStack(spacing: 6) {
                        ForEach([("en", "EN"), ("de", "DE"), ("ar", "AR")], id: \.0) { code, label in
                            let sel = (vm.settings.languageCode.isEmpty && code == "en") || vm.settings.languageCode == code
                            Button {
                                vm.setLanguage(code)
                            } label: {
                                Text(label)
                                    .font(SolFont.body(11, weight: .bold))
                                    .foregroundStyle(sel ? Color(hex: 0x261400) : SolPalette.text)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(sel ? AnyShapeStyle(SolPalette.goldGradient) : AnyShapeStyle(SolPalette.panel), in: Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                TabView(selection: $page) {
                    onboardingSlide(
                        title: L10n.tr("intro_title"),
                        bodyText: L10n.tr("intro_1"),
                        art: AnyView(DawnAltarView(size: 168))
                    ).tag(0)

                    onboardingSlide(
                        title: L10n.tr("nav_heroes"),
                        bodyText: L10n.tr("intro_2"),
                        art: AnyView(
                            HStack(spacing: -8) {
                                HeroSpriteView(look: 0, size: 86)
                                HeroSpriteView(look: 1, size: 96)
                                HeroSpriteView(look: 2, size: 86)
                            }
                        )
                    ).tag(1)

                    onboardingSlide(
                        title: L10n.tr("rk_title"),
                        bodyText: L10n.tr("intro_3"),
                        art: AnyView(
                            HStack(spacing: 16) {
                                ChestArtView(kind: .gold, size: 82)
                                GearArtView(slot: .weapon, rarity: .legendary, size: 76)
                            }
                        )
                    ).tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button {
                    if page < 2 {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) { page += 1 }
                    } else {
                        vm.settings.onboardingDone = true
                        StorageService.saveSettings(vm.settings)
                        Haptics.success()
                    }
                } label: {
                    Text(page < 2 ? L10n.tr("continue_btn") : L10n.tr("intro_start"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(GoldButtonStyle(enabled: true))
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
            }
        }
    }

    private func onboardingSlide(title: String, bodyText: String, art: AnyView) -> some View {
        VStack(spacing: 22) {
            Spacer()
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [SolPalette.gold.opacity(0.22), .clear], center: .center, startRadius: 10, endRadius: 115))
                    .frame(width: 220, height: 220)
                art
            }
            Text(title)
                .font(SolFont.display(26))
                .foregroundStyle(SolPalette.goldLight)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Text(bodyText)
                .font(SolFont.body(15))
                .foregroundStyle(SolPalette.text.opacity(0.9))
                .multilineTextAlignment(.center)
                .lineSpacing(4)
                .padding(.horizontal, 28)
            Spacer()
        }
    }
}

// MARK: - Offline Earnings Modal
public struct OfflineEarningsModal: View {
    @ObservedObject public var vm: GameViewModel
    public let reward: OfflineReward

    public var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()
            FantasyCard(borderColor: SolPalette.gold, glowColor: SolPalette.gold, padding: 20, cornerRadius: 24) {
                VStack(spacing: 16) {
                    ZStack {
                        ParticleBurstView(color: SolPalette.gold)
                            .frame(width: 110, height: 110)
                        DawnAltarView(size: 86)
                    }

                    Text(L10n.tr("ios_offline_welcome"))
                        .font(SolFont.display(22))
                        .foregroundStyle(SolPalette.goldLight)

                    Text(L10n.fmt("ios_offline_away", Num.duration(reward.cappedSeconds, units: L10n.durationUnits)))
                        .font(SolFont.body(13.5, weight: .medium))
                        .foregroundStyle(SolPalette.muted)
                        .multilineTextAlignment(.center)

                    HStack(spacing: 14) {
                        VStack(spacing: 4) {
                            CurrencyIcon(kind: .gold, size: 28)
                            Text("+" + Num.format(reward.gold, sci: vm.settings.scientificNotation))
                                .font(SolFont.number(18, weight: .heavy))
                                .foregroundStyle(SolPalette.goldLight)
                            Text(L10n.tr("gold"))
                                .font(SolFont.body(11))
                                .foregroundStyle(SolPalette.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(SolPalette.bg2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                        VStack(spacing: 4) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(SolPalette.ember)
                                .frame(height: 28)
                            Text(reward.kills.formatted(.number.locale(Locale(identifier: L10n.activeLanguageCode))))
                                .font(SolFont.number(18, weight: .heavy))
                                .foregroundStyle(.white)
                            Text(L10n.tr("stat_line_kills"))
                                .font(SolFont.body(11))
                                .foregroundStyle(SolPalette.muted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(SolPalette.bg2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }

                    VStack(spacing: 10) {
                        Button {
                            vm.collectOffline(doubleWithAd: true)
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "play.rectangle.fill")
                                Text(L10n.tr("ios_offline_double"))
                                Text("(+" + Num.format(reward.gold * 2, sci: vm.settings.scientificNotation) + ")")
                                    .font(SolFont.number(13, weight: .heavy))
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(EmberButtonStyle(enabled: true))

                        Button {
                            vm.collectOffline(doubleWithAd: false)
                        } label: {
                            Text(L10n.tr("ios_offline_claim"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GoldButtonStyle(enabled: true))
                    }
                }
            }
            .padding(.horizontal, 24)
        }
    }
}

// MARK: - Chest Reveal Modal
public struct ChestRevealModal: View {
    @ObservedObject public var vm: GameViewModel
    public let result: ChestResult

    public var body: some View {
        ZStack {
            Color.black.opacity(0.76).ignoresSafeArea()
            FantasyCard(borderColor: SolPalette.gold, glowColor: SolPalette.gold, padding: 20, cornerRadius: 24) {
                VStack(spacing: 14) {
                    ZStack {
                        ParticleBurstView(color: SolPalette.gold)
                            .frame(width: 120, height: 120)
                        ChestArtView(kind: result.kind, size: 78)
                    }

                    Text(L10n.chestName(result.kind))
                        .font(SolFont.display(22))
                        .foregroundStyle(SolPalette.goldLight)

                    HStack(spacing: 14) {
                        HStack(spacing: 5) {
                            CurrencyIcon(kind: .gold, size: 18)
                            Text("+" + Num.format(result.gold, sci: vm.settings.scientificNotation))
                                .font(SolFont.number(15, weight: .bold))
                                .foregroundStyle(SolPalette.goldLight)
                        }
                        if result.gems > 0 {
                            HStack(spacing: 5) {
                                CurrencyIcon(kind: .gem, size: 18)
                                Text("+\(result.gems)")
                                    .font(SolFont.number(15, weight: .bold))
                                    .foregroundStyle(SolPalette.gem)
                            }
                        }
                    }

                    VStack(spacing: 8) {
                        ForEach(result.items) { item in
                            HStack(spacing: 10) {
                                GearArtView(slot: item.slot, rarity: item.rarity, size: 42)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(L10n.gearName(item))
                                        .font(SolFont.body(13, weight: .bold))
                                        .foregroundStyle(.white)
                                    Text("\(L10n.rarityName(item.rarity)) · \(Num.pct(Engine.itemStat(item))) \(L10n.slotStat(item.slot))")
                                        .font(SolFont.body(11, weight: .semibold))
                                        .foregroundStyle(SolPalette.rarityColor(item.rarity))
                                }
                                Spacer()
                            }
                            .padding(8)
                            .background(SolPalette.bg2, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        }
                    }

                    Button {
                        vm.closeChestReveal()
                    } label: {
                        Text(L10n.tr("ok"))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GoldButtonStyle(enabled: true))
                }
            }
            .padding(.horizontal, 24)
        }
    }
}

// MARK: - Remove Ads Pro Paywall Sheet
public struct RemoveAdsSheet: View {
    @ObservedObject public var vm: GameViewModel
    @Environment(\.dismiss) private var dismiss

    public var body: some View {
        ZStack {
            SolPalette.bgGradient.ignoresSafeArea()
            VStack(spacing: 18) {
                HStack {
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundStyle(SolPalette.muted)
                    }
                    .buttonStyle(.plain)
                }

                ZStack {
                    Circle()
                        .fill(RadialGradient(colors: [SolPalette.gold.opacity(0.32), .clear], center: .center, startRadius: 8, endRadius: 72))
                        .frame(width: 130, height: 130)
                    Image(systemName: "crown.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(SolPalette.goldGradient)
                        .shadow(color: SolPalette.gold.opacity(0.6), radius: 12)
                }

                Text(L10n.tr("ios_remove_ads_title"))
                    .font(SolFont.display(26))
                    .foregroundStyle(SolPalette.goldLight)

                Text(L10n.tr("ios_remove_ads_desc"))
                    .font(SolFont.body(14))
                    .foregroundStyle(SolPalette.text.opacity(0.9))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 12)

                FantasyCard(borderColor: SolPalette.gold.opacity(0.5)) {
                    VStack(alignment: .leading, spacing: 12) {
                        perkRow("nosign", "No banner ads on any menu screen")
                        perkRow("sparkles", "No interstitial breaks after chests or Rekindle")
                        perkRow("gift.fill", "Optional rewarded ×2 bonuses stay available")
                        perkRow("checkmark.shield.fill", "One-time purchase — no subscription")
                    }
                }

                Spacer()

                if vm.store.isPro {
                    Text(L10n.tr("ios_remove_ads_owned"))
                        .font(SolFont.heading(16))
                        .foregroundStyle(SolPalette.good)
                } else {
                    Button {
                        Task {
                            await vm.store.purchaseRemoveAds()
                            if let msg = vm.store.statusMessage { vm.showToast(msg) }
                            if vm.store.isPro { dismiss() }
                        }
                    } label: {
                        HStack {
                            Text(L10n.tr("ios_remove_ads_title"))
                            Spacer()
                            Text(vm.store.displayPrice)
                                .font(SolFont.number(16, weight: .heavy))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GoldButtonStyle(enabled: !vm.store.isBusy))
                    .disabled(vm.store.isBusy)
                }

                Button {
                    Task {
                        await vm.store.restorePurchases()
                        if let msg = vm.store.statusMessage { vm.showToast(msg) }
                        if vm.store.isPro { dismiss() }
                    }
                } label: {
                    Text(L10n.tr("ios_restore_purchases"))
                        .font(SolFont.body(13, weight: .semibold))
                        .foregroundStyle(SolPalette.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(22)
        }
    }

    private func perkRow(_ icon: String, _ text: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(SolPalette.gold)
                .frame(width: 24)
            Text(text)
                .font(SolFont.body(13.5, weight: .medium))
                .foregroundStyle(.white)
            Spacer()
        }
    }
}

// MARK: - Daily Login Modal
public struct DailyLoginModal: View {
    @ObservedObject public var vm: GameViewModel

    public var body: some View {
        let now = vm.effectiveNowMs()
        let today = GameViewModel.todayDayNumber(nowWall: now)
        let avail = Engine.loginAvailable(vm.state, today: today)
        let activeIdx = Engine.loginRewardIndex(vm.state)

        return ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()
            FantasyCard(borderColor: SolPalette.gold, glowColor: SolPalette.gold, padding: 18, cornerRadius: 22) {
                VStack(spacing: 14) {
                    Text(L10n.tr("daily_title"))
                        .font(SolFont.display(20))
                        .foregroundStyle(SolPalette.goldLight)

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        ForEach(Array(LoginReward.allCases.enumerated()), id: \.offset) { idx, reward in
                            let current = idx == activeIdx
                            HStack(spacing: 8) {
                                Text("D\(idx + 1)")
                                    .font(SolFont.number(12, weight: .heavy))
                                    .foregroundStyle(current ? SolPalette.goldLight : SolPalette.muted)
                                Text(L10n.loginRewardName(reward))
                                    .font(SolFont.body(11, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .lineLimit(2)
                                Spacer(minLength: 0)
                            }
                            .padding(9)
                            .background(current ? SolPalette.panelHigh : SolPalette.bg2, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous).strokeBorder(current ? SolPalette.gold : SolPalette.stroke, lineWidth: current ? 1.5 : 1))
                        }
                    }

                    HStack(spacing: 10) {
                        Button { vm.showDailyModal = false } label: {
                            Text(L10n.tr("close"))
                                .font(SolFont.body(14, weight: .bold))
                                .foregroundStyle(SolPalette.muted)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .background(SolPalette.bg2, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)

                        Button { vm.claimDailyLogin() } label: {
                            Text(avail ? L10n.tr("claim") : L10n.tr("done"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GoldButtonStyle(enabled: avail))
                        .disabled(!avail)
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

// MARK: - Boss Failed Modal
public struct BossFailedModal: View {
    @ObservedObject public var vm: GameViewModel

    public var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()
            FantasyCard(borderColor: SolPalette.ember, glowColor: SolPalette.ember, padding: 20, cornerRadius: 22) {
                VStack(spacing: 14) {
                    Image(systemName: "shield.slash.fill")
                        .font(.system(size: 42))
                        .foregroundStyle(SolPalette.ember)
                    Text(L10n.tr("bf_title"))
                        .font(SolFont.display(20))
                        .foregroundStyle(SolPalette.goldLight)
                    Text(L10n.tr("bf_text"))
                        .font(SolFont.body(13.5))
                        .foregroundStyle(SolPalette.text.opacity(0.9))
                        .multilineTextAlignment(.center)

                    Button { vm.rallyBossWithAd() } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "play.rectangle.fill")
                            Text(L10n.tr("ios_rally_boss"))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(EmberButtonStyle(enabled: true))

                    Button { vm.showBossFailed = false } label: {
                        Text(L10n.tr("bf_later"))
                            .font(SolFont.body(14, weight: .bold))
                            .foregroundStyle(SolPalette.muted)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 26)
        }
    }
}

// MARK: - Item Inspector Sheet
public struct ItemDetailSheet: View {
    @ObservedObject public var vm: GameViewModel
    public let item: GearItem

    public var body: some View {
        let current = vm.state.item(item.id) ?? item
        let isEq = vm.state.equipped[current.slot] == current.id
        let upCost = Engine.upgradeCost(current)
        let maxed = current.level >= current.rarity.maxLevel
        let rc = SolPalette.rarityColor(current.rarity)

        return ZStack {
            SolPalette.bgGradient.ignoresSafeArea()
            VStack(spacing: 16) {
                GearArtView(slot: current.slot, rarity: current.rarity, size: 78)
                Text(L10n.gearName(current))
                    .font(SolFont.display(22))
                    .foregroundStyle(.white)
                Text("\(L10n.rarityName(current.rarity)) · Lv \(current.level)/\(current.rarity.maxLevel)")
                    .font(SolFont.number(13, weight: .bold))
                    .foregroundStyle(rc)
                Text("\(Num.pct(Engine.itemStat(current))) \(L10n.slotStat(current.slot))")
                    .font(SolFont.number(17, weight: .heavy))
                    .foregroundStyle(SolPalette.goldLight)

                HStack(spacing: 10) {
                    if !isEq {
                        Button { vm.equipItem(current.id) } label: {
                            Text(L10n.tr("equip")).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GoldButtonStyle(enabled: true))
                    }
                    if !maxed {
                        Button { vm.upgradeItem(current.id) } label: {
                            HStack(spacing: 5) {
                                CurrencyIcon(kind: .essence, size: 15)
                                Text("\(upCost)")
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(GoldButtonStyle(enabled: vm.state.essence >= upCost))
                        .disabled(vm.state.essence < upCost)
                    }
                }

                if !isEq {
                    Button { vm.salvageItem(current.id) } label: {
                        HStack(spacing: 5) {
                            Text(L10n.tr("salvage").replacingOccurrences(of: "+%1$@", with: "").replacingOccurrences(of: "%1$@", with: "").trimmingCharacters(in: .whitespaces))
                            CurrencyIcon(kind: .essence, size: 14)
                            Text("+\(Engine.salvageValue(current))")
                        }
                        .font(SolFont.body(13, weight: .bold))
                        .foregroundStyle(SolPalette.bad)
                    }
                    .buttonStyle(.plain)
                }

                Button { vm.inspectedItem = nil } label: {
                    Text(L10n.tr("close"))
                        .font(SolFont.body(14, weight: .semibold))
                        .foregroundStyle(SolPalette.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(24)
        }
        .presentationDetents([.medium])
    }
}

// MARK: - Skill Detail Sheet
public struct SkillDetailSheet: View {
    @ObservedObject public var vm: GameViewModel
    public let skillId: SkillId

    public var body: some View {
        let sk = vm.state.skill(skillId)
        let unlocked = Engine.skillUnlocked(vm.state, skillId)
        let upCost = Engine.skillUpgradeCost(sk.level)
        let maxed = sk.level >= SkillId.maxLevel

        return ZStack {
            SolPalette.bgGradient.ignoresSafeArea()
            VStack(spacing: 14) {
                Text(L10n.skillName(skillId))
                    .font(SolFont.display(22))
                    .foregroundStyle(SolPalette.goldLight)
                Text("Lv \(sk.level) / \(SkillId.maxLevel)")
                    .font(SolFont.number(13, weight: .bold))
                    .foregroundStyle(SolPalette.teal)
                Text(L10n.skillDesc(skillId, level: sk.level, state: vm.state))
                    .font(SolFont.body(14))
                    .foregroundStyle(SolPalette.text)
                    .multilineTextAlignment(.center)
                if unlocked && !maxed {
                    Button { vm.upgradeSkill(skillId) } label: {
                        HStack(spacing: 6) {
                            Text(L10n.fmt("skill_upgrade", upCost))
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(GoldButtonStyle(enabled: vm.state.gems >= upCost))
                    .disabled(vm.state.gems < upCost)
                } else if !unlocked {
                    Text(L10n.fmt("skill_unlock_at", skillId.unlockLevel))
                        .font(SolFont.body(13, weight: .semibold))
                        .foregroundStyle(SolPalette.ember)
                }
                Button { vm.inspectedSkill = nil } label: {
                    Text(L10n.tr("close"))
                        .font(SolFont.body(14, weight: .semibold))
                        .foregroundStyle(SolPalette.muted)
                }
                .buttonStyle(.plain)
            }
            .padding(24)
        }
        .presentationDetents([.height(290)])
    }
}
