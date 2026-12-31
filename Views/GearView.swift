import SwiftUI

public struct GearView: View {
    @ObservedObject public var vm: GameViewModel
    private var st: GameState { vm.state }

    public var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                // Header + Essence
                HStack {
                    Text(L10n.tr("nav_gear"))
                        .font(SolFont.display(22))
                        .foregroundStyle(SolPalette.goldLight)
                    Spacer()
                    HStack(spacing: 6) {
                        CurrencyIcon(kind: .essence, size: 18)
                        Text(Num.int(st.essence))
                            .font(SolFont.number(14, weight: .bold))
                            .foregroundStyle(SolPalette.essence)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(SolPalette.panel, in: Capsule())
                    .overlay(Capsule().strokeBorder(SolPalette.essence.opacity(0.45), lineWidth: 1))
                }

                // Equipped 2x2 Grid
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(GearSlot.allCases) { slot in
                        equippedSlotCard(slot)
                    }
                }

                // Chest Vault
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.tr("chests"))
                        .font(SolFont.heading(16))
                        .foregroundStyle(SolPalette.goldLight)
                    chestsRow
                }

                // Bag Inventory
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text(L10n.fmt("bag", st.items.count, Engine.maxItems))
                            .font(SolFont.heading(16))
                            .foregroundStyle(SolPalette.goldLight)
                        Spacer()
                        Button {
                            vm.salvageLowItems()
                        } label: {
                            Text(L10n.tr("salvage_low"))
                                .font(SolFont.body(11, weight: .bold))
                                .foregroundStyle(SolPalette.essence)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(SolPalette.panel, in: Capsule())
                                .overlay(Capsule().strokeBorder(SolPalette.essence.opacity(0.5), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    }

                    if st.items.isEmpty {
                        FantasyCard {
                            Text(L10n.tr("ios_no_items"))
                                .font(SolFont.body(13))
                                .foregroundStyle(SolPalette.muted)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                        }
                    } else {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 4), spacing: 8) {
                            ForEach(st.items.sorted { Engine.itemStat($0) > Engine.itemStat($1) }) { item in
                                let isEq = st.equipped[item.slot] == item.id
                                Button {
                                    vm.inspectedItem = item
                                } label: {
                                    VStack(spacing: 4) {
                                        ZStack(alignment: .topTrailing) {
                                            GearArtView(slot: item.slot, rarity: item.rarity, size: 52)
                                            if isEq {
                                                Image(systemName: "checkmark.circle.fill")
                                                    .font(.system(size: 14))
                                                    .foregroundStyle(SolPalette.good)
                                                    .background(Circle().fill(SolPalette.bg))
                                                    .offset(x: 4, y: -4)
                                            }
                                        }
                                        Text("Lv \(item.level)")
                                            .font(SolFont.number(11, weight: .bold))
                                            .foregroundStyle(.white)
                                        Text(Num.pct(Engine.itemStat(item)))
                                            .font(SolFont.number(10, weight: .semibold))
                                            .foregroundStyle(SolPalette.rarityColor(item.rarity))
                                    }
                                    .padding(6)
                                    .frame(maxWidth: .infinity)
                                    .background(SolPalette.panel, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                                            .strokeBorder(isEq ? SolPalette.gold : SolPalette.rarityColor(item.rarity).opacity(0.45), lineWidth: isEq ? 1.5 : 1)
                                    )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }

                FantasyCard(borderColor: SolPalette.essence.opacity(0.5), padding: 12) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack(spacing: 12) {
                            CurrencyIcon(kind: .essence, size: 32)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(L10n.tr("ios_armory_title"))
                                    .font(SolFont.heading(14))
                                    .foregroundStyle(SolPalette.goldLight)
                                Text(L10n.tr("ios_armory_hint"))
                                    .font(SolFont.body(11))
                                    .foregroundStyle(SolPalette.muted)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                        HStack(spacing: 4) {
                            ForEach(Rarity.allCases) { rarity in
                                Text(L10n.rarityName(rarity))
                                    .font(SolFont.body(9, weight: .bold))
                                    .foregroundStyle(SolPalette.rarityColor(rarity))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.65)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 5)
                                    .background(SolPalette.rarityColor(rarity).opacity(0.10), in: RoundedRectangle(cornerRadius: 7))
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 16)
        }
    }

    private func equippedSlotCard(_ slot: GearSlot) -> some View {
        let eq = st.equippedItem(slot)
        let rc = eq.map { SolPalette.rarityColor($0.rarity) } ?? SolPalette.stroke

        return Button {
            if let eq { vm.inspectedItem = eq }
        } label: {
            FantasyCard(borderColor: rc, glowColor: eq != nil ? rc : nil, padding: 11) {
                HStack(spacing: 10) {
                    if let eq {
                        GearArtView(slot: slot, rarity: eq.rarity, size: 44)
                    } else {
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(SolPalette.bg2)
                            .frame(width: 44, height: 44)
                            .overlay(Image(systemName: "plus").foregroundStyle(SolPalette.muted))
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.slotName(slot).uppercased())
                            .font(SolFont.body(10, weight: .bold))
                            .foregroundStyle(SolPalette.muted)
                        if let eq {
                            Text(L10n.gearName(eq))
                                .font(SolFont.body(12, weight: .bold))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                            Text("\(Num.pct(Engine.itemStat(eq))) \(L10n.slotStat(slot))")
                                .font(SolFont.number(11, weight: .bold))
                                .foregroundStyle(rc)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        } else {
                            Text(L10n.tr("empty_slot"))
                                .font(SolFont.body(12))
                                .foregroundStyle(SolPalette.muted)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
        .buttonStyle(.plain)
    }

    private var chestsRow: some View {
        let now = vm.effectiveNowMs()
        let freeReady = Engine.freeChestReady(st, now: now)
        let freeWait = max(0.0, Double(st.nextFreeChestAt - now) / 1000.0)
        let adReady = Engine.adChestReady(st, now: now)
        let adWait = max(0.0, Double(st.nextAdChestAt - now) / 1000.0)

        return HStack(spacing: 8) {
            Button { vm.claimFreeChest() } label: {
                FantasyCard(borderColor: freeReady ? SolPalette.gold : SolPalette.stroke, padding: 10) {
                    VStack(spacing: 5) {
                        ChestArtView(kind: .wood, size: 42)
                        Text(L10n.chestName(.wood))
                            .font(SolFont.body(11, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(freeReady ? L10n.tr("open") : Num.duration(freeWait, units: L10n.durationUnits))
                            .font(SolFont.number(11, weight: .bold))
                            .foregroundStyle(freeReady ? SolPalette.goldLight : SolPalette.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.plain)

            Button { vm.claimAdChestWithAd() } label: {
                FantasyCard(borderColor: adReady ? SolPalette.teal : SolPalette.stroke, padding: 10) {
                    VStack(spacing: 5) {
                        ChestArtView(kind: .silver, size: 42)
                        Text(L10n.chestName(.silver))
                            .font(SolFont.body(11, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        Text(adReady ? L10n.tr("watch_ad") : Num.duration(adWait, units: L10n.durationUnits))
                            .font(SolFont.number(11, weight: .bold))
                            .foregroundStyle(adReady ? SolPalette.teal : SolPalette.muted)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.plain)

            Button { vm.buyGemChest() } label: {
                FantasyCard(borderColor: st.gems >= Engine.gemChestCost ? SolPalette.gem : SolPalette.stroke, padding: 10) {
                    VStack(spacing: 5) {
                        ChestArtView(kind: .gold, size: 42)
                        Text(L10n.chestName(.gold))
                            .font(SolFont.body(11, weight: .bold))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                        HStack(spacing: 3) {
                            CurrencyIcon(kind: .gem, size: 12)
                            Text("\(Engine.gemChestCost)")
                                .font(SolFont.number(11, weight: .bold))
                                .foregroundStyle(SolPalette.gem)
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .buttonStyle(.plain)
        }
    }
}
