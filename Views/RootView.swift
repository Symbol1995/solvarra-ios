import SwiftUI

public struct RootView: View {
    @ObservedObject public var vm: GameViewModel
    @State private var showRemoveAdsSheet = false

    public var body: some View {
        ZStack {
            SolPalette.bgGradient.ignoresSafeArea()

            if !vm.screenshotMode && !vm.settings.onboardingDone {
                OnboardingView(vm: vm)
            } else {
                VStack(spacing: 0) {
                    topCurrencyBar

                    // Main Tab Content
                    Group {
                        switch vm.selectedTab {
                        case .battle: BattleView(vm: vm)
                        case .heroes: HeroesView(vm: vm)
                        case .gear: GearView(vm: vm)
                        case .rekindle: RekindleView(vm: vm)
                        case .more: MoreView(vm: vm, showRemoveAdsSheet: $showRemoveAdsSheet)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    // Banner Ad ONLY on non-gameplay menu tabs (NEVER on Battle)
                    if vm.selectedTab != .battle && vm.ads.shouldShowBanner(isPro: vm.store.isPro) {
                        AdBannerContainer(width: UIScreen.main.bounds.width)
                            .frame(height: 54)
                            .background(SolPalette.bgDeep)
                    }

                    customTabBar
                }

                // Region transition banner
                if let banner = vm.bannerNotice {
                    VStack {
                        Text(banner)
                            .font(SolFont.display(16))
                            .foregroundStyle(SolPalette.goldLight)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 10)
                            .background(SolPalette.panelHigh.opacity(0.95), in: Capsule())
                            .overlay(Capsule().strokeBorder(SolPalette.gold, lineWidth: 1.2))
                            .shadow(color: SolPalette.gold.opacity(0.35), radius: 10)
                            .padding(.top, 64)
                        Spacer()
                    }
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Toast message
                if let toast = vm.toastMessage {
                    VStack {
                        Spacer()
                        Text(toast)
                            .font(SolFont.body(13, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 9)
                            .background(Color.black.opacity(0.82), in: Capsule())
                            .overlay(Capsule().strokeBorder(SolPalette.gold.opacity(0.5), lineWidth: 1))
                            .padding(.bottom, 90)
                    }
                    .transition(.opacity)
                }

                // Modals
                if let off = vm.offlineReward {
                    OfflineEarningsModal(vm: vm, reward: off)
                }
                if let chest = vm.chestReveal {
                    ChestRevealModal(vm: vm, result: chest)
                }
                if vm.showDailyModal {
                    DailyLoginModal(vm: vm)
                }
                if vm.showBossFailed {
                    BossFailedModal(vm: vm)
                }
            }
        }
        .sheet(isPresented: $showRemoveAdsSheet) {
            RemoveAdsSheet(vm: vm)
        }
        .sheet(item: $vm.inspectedItem) { item in
            ItemDetailSheet(vm: vm, item: item)
        }
        .sheet(item: $vm.inspectedSkill) { sk in
            SkillDetailSheet(vm: vm, skillId: sk)
        }
        .alert(L10n.tr("ios_rekindle_confirm_title"), isPresented: $vm.showRekindleConfirm) {
            Button(L10n.tr("ios_cancel"), role: .cancel) {}
            Button(L10n.tr("ios_confirm"), role: .destructive) { vm.confirmRekindle() }
        } message: {
            let gain = Engine.shardsFor(vm.state)
            Text(L10n.fmt("ios_rekindle_confirm_body", Num.int(gain), Num.int(gain * 10)))
        }
    }

    // MARK: - Top Currency HUD
    private var topCurrencyBar: some View {
        let st = vm.state
        let xpFrac = max(0, min(1, st.cmdXp / max(1, Engine.xpNeed(st.cmdLevel))))

        return HStack(spacing: 10) {
            // Commander XP Ring
            ZStack {
                Circle()
                    .stroke(SolPalette.panelHigh, lineWidth: 3.5)
                    .frame(width: 40, height: 40)
                Circle()
                    .trim(from: 0, to: CGFloat(xpFrac))
                    .stroke(SolPalette.teal, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .frame(width: 40, height: 40)
                Text("\(st.cmdLevel)")
                    .font(SolFont.number(14, weight: .heavy))
                    .foregroundStyle(.white)
            }

            // Gold + Gold/s
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 5) {
                    CurrencyIcon(kind: .gold, size: 17)
                    Text(Num.format(st.gold, sci: vm.settings.scientificNotation))
                        .font(SolFont.number(16, weight: .heavy))
                        .foregroundStyle(SolPalette.goldLight)
                }
                Text(L10n.fmt("per_sec", Num.format(Engine.idleGoldPerSecond(st), sci: vm.settings.scientificNotation)))
                    .font(SolFont.number(11, weight: .semibold))
                    .foregroundStyle(SolPalette.muted)
            }

            Spacer(minLength: 4)

            // Gems pill
            HStack(spacing: 4) {
                CurrencyIcon(kind: .gem, size: 14)
                Text(Num.int(st.gems))
                    .font(SolFont.number(13, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(SolPalette.panel, in: Capsule())
            .overlay(Capsule().strokeBorder(SolPalette.gem.opacity(0.4), lineWidth: 1))

            // Sunshards pill
            HStack(spacing: 4) {
                CurrencyIcon(kind: .shard, size: 14)
                Text(Num.int(st.shards))
                    .font(SolFont.number(13, weight: .bold))
                    .foregroundStyle(.white)
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(SolPalette.panel, in: Capsule())
            .overlay(Capsule().strokeBorder(SolPalette.shard.opacity(0.4), lineWidth: 1))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }

    // MARK: - Custom Dark-Fantasy Bottom Tab Bar
    private var customTabBar: some View {
        HStack(spacing: 4) {
            ForEach(MainTab.allCases) { tab in
                let selected = vm.selectedTab == tab
                let badge = hasBadge(tab)
                Button {
                    vm.selectedTab = tab
                    Haptics.tap()
                } label: {
                    VStack(spacing: 4) {
                        ZStack(alignment: .topTrailing) {
                            Image(systemName: tab.icon)
                                .font(.system(size: 19, weight: .bold))
                                .foregroundStyle(selected ? SolPalette.gold : SolPalette.muted)
                            if badge {
                                Circle()
                                    .fill(SolPalette.ember)
                                    .frame(width: 8, height: 8)
                                    .offset(x: 5, y: -3)
                            }
                        }
                        Text(L10n.tr(tab.titleKey))
                            .font(SolFont.body(11, weight: selected ? .bold : .semibold))
                            .foregroundStyle(selected ? SolPalette.goldLight : SolPalette.muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(selected ? SolPalette.panelHigh.opacity(0.95) : Color.clear)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(selected ? SolPalette.gold.opacity(0.45) : Color.clear, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("tab_\(tab.rawValue)")
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 6)
        .padding(.bottom, 6)
        .background(
            SolPalette.bgDeep.opacity(0.96)
                .overlay(Rectangle().fill(SolPalette.stroke.opacity(0.45)).frame(height: 1), alignment: .top)
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func hasBadge(_ tab: MainTab) -> Bool {
        switch tab {
        case .battle: return false
        case .heroes: return vm.hasHeroBadge
        case .gear: return vm.hasGearBadge
        case .rekindle: return vm.hasRekindleBadge
        case .more: return vm.hasMoreBadge
        }
    }
}
