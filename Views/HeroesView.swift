import SwiftUI

public struct HeroesView: View {
    @ObservedObject public var vm: GameViewModel
    private var st: GameState { vm.state }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 12) {
                // Header & Buy Multiplier Picker
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.tr("nav_heroes"))
                            .font(SolFont.display(22))
                            .foregroundStyle(SolPalette.goldLight)
                        Text(L10n.tr("party_dps") + " " + Num.format(Engine.dps(st), sci: vm.settings.scientificNotation))
                            .font(SolFont.number(12, weight: .semibold))
                            .foregroundStyle(SolPalette.muted)
                    }
                    Spacer()
                    HStack(spacing: 4) {
                        ForEach(BuyMode.allCases) { mode in
                            Button {
                                vm.buyMode = mode
                                Haptics.tap()
                            } label: {
                                Text(mode.label)
                                    .font(SolFont.number(12, weight: .bold))
                                    .foregroundStyle(vm.buyMode == mode ? Color(hex: 0x261400) : SolPalette.text)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .fill(vm.buyMode == mode ? AnyShapeStyle(SolPalette.goldGradient) : AnyShapeStyle(Color.clear))
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(3)
                    .background(SolPalette.panel, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(SolPalette.stroke, lineWidth: 1))
                }

                commanderCard

                ForEach(Heroes.all) { hero in
                    heroCard(hero)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 16)
        }
    }

    private var commanderCard: some View {
        let count = vm.buyMode == .max ? max(1, Engine.maxAffordable(base: 8.0, growth: Engine.tapGrowth, level: st.tapLevel - 1, gold: st.gold)) : vm.buyMode.rawValue
        let cost = Engine.tapCost(st.tapLevel, n: count)
        let canBuy = st.gold >= cost

        return FantasyCard(borderColor: SolPalette.teal.opacity(0.65), glowColor: SolPalette.teal) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(SolPalette.teal.opacity(0.18))
                        .frame(width: 54, height: 54)
                    Image(systemName: "bolt.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(SolPalette.teal)
                }
                .overlay(Circle().strokeBorder(SolPalette.teal.opacity(0.7), lineWidth: 1.5))

                VStack(alignment: .leading, spacing: 3) {
                    Text(L10n.tr("tap_upgrade"))
                        .font(SolFont.heading(15))
                        .foregroundStyle(.white)
                    Text("Lv \(st.tapLevel) · \(Num.format(Engine.tapDamage(st), sci: vm.settings.scientificNotation))")
                        .font(SolFont.number(12, weight: .bold))
                        .foregroundStyle(SolPalette.teal)
                    Text(L10n.fmt("cmd_bonus", Num.pct(Engine.cmdMult(st) - 1, plus: true), Num.pct(0.02 * Double(st.cmdLevel - 1), plus: true)))
                        .font(SolFont.body(11))
                        .foregroundStyle(SolPalette.muted)
                        .lineLimit(2)
                }

                Spacer(minLength: 4)

                Button {
                    vm.buyTap()
                } label: {
                    VStack(spacing: 2) {
                        Text("+\(count)")
                            .font(SolFont.number(12, weight: .heavy))
                        HStack(spacing: 4) {
                            CurrencyIcon(kind: .gold, size: 13)
                            Text(Num.format(cost, sci: vm.settings.scientificNotation))
                                .font(SolFont.number(12, weight: .heavy))
                        }
                    }
                    .frame(minWidth: 74)
                }
                .buttonStyle(GoldButtonStyle(enabled: canBuy, compact: true))
                .disabled(!canBuy)
            }
        }
    }

    private func heroCard(_ hero: HeroDef) -> some View {
        let unlocked = Engine.heroUnlocked(st, hero)
        let lvl = st.heroLevel(hero.id)
        let count = vm.buyMode == .max ? max(1, Engine.maxAffordable(base: hero.baseCost, growth: Engine.heroGrowth, level: lvl, gold: st.gold)) : vm.buyMode.rawValue
        let cost = Engine.heroCost(hero, level: lvl, n: count)
        let canBuy = unlocked && st.gold >= cost
        let dps = Engine.heroDps(st, hero)
        let nextM = Engine.nextMilestone(lvl)

        return FantasyCard(borderColor: canBuy ? SolPalette.gold.opacity(0.6) : SolPalette.stroke, padding: 12) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(SolPalette.bg2)
                        .frame(width: 56, height: 56)
                    HeroSpriteView(look: hero.look, size: 50)
                        .opacity(unlocked ? 1 : 0.35)
                }
                .overlay(Circle().strokeBorder(lvl > 0 ? SolPalette.gold.opacity(0.75) : SolPalette.stroke, lineWidth: 1.5))

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(L10n.heroName(hero.id))
                            .font(SolFont.heading(15))
                            .foregroundStyle(.white)
                        Text("· " + L10n.heroClass(hero.id))
                            .font(SolFont.body(12, weight: .medium))
                            .foregroundStyle(SolPalette.muted)
                    }

                    if !unlocked {
                        Text(L10n.fmt("hero_locked", hero.unlockStage))
                            .font(SolFont.body(12, weight: .semibold))
                            .foregroundStyle(SolPalette.ember)
                    } else {
                        HStack(spacing: 8) {
                            Text("Lv \(lvl)")
                                .font(SolFont.number(12, weight: .bold))
                                .foregroundStyle(SolPalette.teal)
                            Text(L10n.fmt("dps_value", Num.format(dps, sci: vm.settings.scientificNotation)))
                                .font(SolFont.number(12, weight: .bold))
                                .foregroundStyle(SolPalette.goldLight)
                        }
                        if Engine.perkActive(lvl) {
                            Text(L10n.perkText(hero.perk, value: Engine.perkValue(hero.perk, level: lvl)))
                                .font(SolFont.body(11, weight: .medium))
                                .foregroundStyle(SolPalette.text.opacity(0.9))
                        } else {
                            Text(L10n.tr("perk_locked"))
                                .font(SolFont.body(11))
                                .foregroundStyle(SolPalette.muted)
                        }
                        Text(L10n.fmt("milestone", nextM))
                            .font(SolFont.body(11, weight: .semibold))
                            .foregroundStyle(Color(hex: 0xD0C0FF))
                    }
                }

                Spacer(minLength: 4)

                if unlocked {
                    Button {
                        vm.buyHero(hero.id)
                    } label: {
                        VStack(spacing: 2) {
                            Text(lvl == 0 ? L10n.tr("recruit") : "+\(count)")
                                .font(SolFont.number(12, weight: .heavy))
                            HStack(spacing: 4) {
                                CurrencyIcon(kind: .gold, size: 13)
                                Text(Num.format(cost, sci: vm.settings.scientificNotation))
                                    .font(SolFont.number(12, weight: .heavy))
                            }
                        }
                        .frame(minWidth: 74)
                    }
                    .buttonStyle(GoldButtonStyle(enabled: canBuy, compact: true))
                    .disabled(!canBuy)
                }
            }
        }
    }
}
