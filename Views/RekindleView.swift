import SwiftUI

public struct RekindleView: View {
    @ObservedObject public var vm: GameViewModel
    @State private var selectedTalent: TalentId = .resolve
    private var st: GameState { vm.state }

    public var body: some View {
        let gain = Engine.shardsFor(st)
        let bonusPct = Num.pct(Engine.shardMult(st) - 1, plus: true)

        return ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 14) {
                // Dawn Altar Hero Card
                FantasyCard(borderColor: SolPalette.gold.opacity(0.65), glowColor: SolPalette.ember) {
                    VStack(spacing: 12) {
                        HStack(spacing: 14) {
                            DawnAltarView(size: 104)
                            VStack(alignment: .leading, spacing: 5) {
                                Text(L10n.tr("rk_title"))
                                    .font(SolFont.display(20))
                                    .foregroundStyle(SolPalette.goldLight)
                                HStack(spacing: 6) {
                                    CurrencyIcon(kind: .shard, size: 18)
                                    Text(Num.int(st.shards))
                                        .font(SolFont.number(18, weight: .heavy))
                                        .foregroundStyle(.white)
                                }
                                Text(L10n.fmt("rk_total", Num.int(st.shardsTotal), bonusPct))
                                    .font(SolFont.body(12, weight: .semibold))
                                    .foregroundStyle(SolPalette.muted)
                                Text(L10n.fmt("rk_next", st.maxStage))
                                    .font(SolFont.body(12))
                                    .foregroundStyle(SolPalette.muted)
                            }
                            Spacer(minLength: 0)
                        }

                        Text(L10n.fmt("rk_desc", "+10%"))
                            .font(SolFont.body(12.5))
                            .foregroundStyle(SolPalette.text.opacity(0.9))
                            .fixedSize(horizontal: false, vertical: true)

                        if gain > 0 {
                            Button {
                                vm.showRekindleConfirm = true
                            } label: {
                                HStack(spacing: 8) {
                                    CurrencyIcon(kind: .shard, size: 18)
                                    Text(L10n.fmt("rk_button", Num.int(gain)))
                                }
                                .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(EmberButtonStyle(enabled: true))
                        } else {
                            VStack(spacing: 6) {
                                ShimmerProgressBar(progress: Double(st.maxStage) / Double(Engine.rekindleMinStage), tint: SolPalette.ember, height: 8)
                                Text(L10n.tr("ios_rekindle_locked"))
                                    .font(SolFont.body(12, weight: .semibold))
                                    .foregroundStyle(SolPalette.muted)
                            }
                        }
                    }
                }

                // Selected Talent Inspector Card
                talentDetailCard(selectedTalent)

                // 3-Branch Talent Trees
                ForEach(Branch.allCases) { branch in
                    branchCard(branch)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 16)
        }
    }

    private func talentDetailCard(_ t: TalentId) -> some View {
        let lvl = st.talent(t)
        let maxed = lvl >= t.maxLevel
        let avail = Engine.talentAvailable(st, t)
        let cost = t.cost(level: lvl)
        let canBuy = !maxed && avail && st.shards >= cost

        return FantasyCard(borderColor: SolPalette.gold.opacity(0.55), padding: 12) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(L10n.talentName(t))
                            .font(SolFont.heading(15))
                            .foregroundStyle(SolPalette.goldLight)
                        Text("\(lvl)/\(t.maxLevel)")
                            .font(SolFont.number(12, weight: .bold))
                            .foregroundStyle(SolPalette.teal)
                    }
                    Text(L10n.talentDesc(t))
                        .font(SolFont.body(12))
                        .foregroundStyle(SolPalette.text.opacity(0.9))
                    if let req = t.requires, !avail {
                        Text(L10n.fmt("talent_requires", L10n.talentName(req)))
                            .font(SolFont.body(11, weight: .semibold))
                            .foregroundStyle(SolPalette.ember)
                    }
                }
                Spacer(minLength: 4)
                if maxed {
                    Text(L10n.tr("maxed"))
                        .font(SolFont.body(12, weight: .bold))
                        .foregroundStyle(SolPalette.good)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(SolPalette.good.opacity(0.16), in: Capsule())
                } else {
                    Button {
                        vm.buyTalent(t)
                    } label: {
                        HStack(spacing: 4) {
                            CurrencyIcon(kind: .shard, size: 14)
                            Text(Num.int(cost))
                                .font(SolFont.number(13, weight: .heavy))
                        }
                    }
                    .buttonStyle(GoldButtonStyle(enabled: canBuy, compact: true))
                    .disabled(!canBuy)
                }
            }
        }
    }

    private func branchCard(_ branch: Branch) -> some View {
        let nodes = TalentId.allCases.filter { $0.branch == branch }
        let accent: Color = branch == .might ? SolPalette.ember : (branch == .fortune ? SolPalette.gold : SolPalette.teal)
        let rows = (nodes.map(\.row).max() ?? 0) + 1

        return FantasyCard(borderColor: accent.opacity(0.45), padding: 12) {
            VStack(alignment: .leading, spacing: 10) {
                Text(L10n.branchName(branch).uppercased())
                    .font(SolFont.heading(14))
                    .tracking(1.0)
                    .foregroundStyle(accent)

                VStack(spacing: 12) {
                    ForEach(0..<rows, id: \.self) { row in
                        HStack(spacing: 8) {
                            ForEach(0..<3, id: \.self) { col in
                                if let t = nodes.first(where: { $0.row == row && $0.col == col }) {
                                    talentNode(t, accent: accent)
                                } else {
                                    Spacer().frame(maxWidth: .infinity)
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    private func talentSymbol(_ t: TalentId) -> String {
        switch t {
        case .resolve: return "flame.fill"
        case .ironFist: return "hand.raised.fill"
        case .keenEye: return "eye.fill"
        case .giantsbane: return "shield.lefthalf.filled"
        case .dawnbreaker: return "sun.max.fill"
        case .gilded: return "dollarsign.circle.fill"
        case .lucky: return "sparkles"
        case .chestKeeper: return "shippingbox.fill"
        case .harvest: return "leaf.fill"
        case .midasTouch: return "wand.and.stars"
        case .longRest: return "moon.zzz.fill"
        case .dreamwork: return "moon.stars.fill"
        case .quicken: return "hare.fill"
        case .headStart: return "flag.fill"
        case .patience: return "hourglass"
        }
    }

    private func talentNode(_ t: TalentId, accent: Color) -> some View {
        let lvl = st.talent(t)
        let avail = Engine.talentAvailable(st, t)
        let isSel = selectedTalent == t

        return Button {
            selectedTalent = t
            Haptics.tap()
        } label: {
            VStack(spacing: 4) {
                ZStack {
                    Circle()
                        .fill(lvl > 0 ? accent.opacity(0.26) : SolPalette.bg2)
                        .frame(width: 48, height: 48)
                    Circle()
                        .strokeBorder(isSel ? SolPalette.goldLight : (lvl > 0 ? accent : SolPalette.stroke), lineWidth: isSel ? 2.4 : 1.4)
                        .frame(width: 48, height: 48)
                    Image(systemName: avail ? talentSymbol(t) : "lock.fill")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(lvl > 0 ? accent : (avail ? .white : SolPalette.muted))
                }
                Text(L10n.talentName(t))
                    .font(SolFont.body(10, weight: .semibold))
                    .foregroundStyle(avail ? .white : SolPalette.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text("\(lvl)/\(t.maxLevel)")
                    .font(SolFont.number(10, weight: .bold))
                    .foregroundStyle(lvl > 0 ? accent : SolPalette.muted)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }
}
