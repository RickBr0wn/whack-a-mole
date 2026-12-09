import SwiftUI

/// The hammer stall: pick a hammer on the shelf to see it up close, then buy
/// or equip it.
struct ShopView: View {
    let viewModel: ShopViewModel
    var onBack: () -> Void = {}

    @Environment(\.playSound) private var playSound

    var body: some View {
        VStack(spacing: 10) {
            header
            GeometryReader { geometry in
                HStack(spacing: 24) {
                    preview(hammerSize: min(120, geometry.size.height * 0.36))
                        .frame(width: geometry.size.width * 0.38)
                    shelf
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background { CarnivalBackgroundView().ignoresSafeArea() }
        .onChange(of: viewModel.purchaseCount) {
            playSound(.victoryFanfare)
        }
        .onChange(of: viewModel.message) { _, message in
            if let message { AccessibilityNotification.Announcement(message.capitalized).post() }
        }
    }

    private var header: some View {
        HStack {
            IconCandyButton(icon: .back, variant: .secondary, diameter: 48, action: onBack)
            Spacer()
            CarnivalText(String(localized: "HAMMER SHOP"), size: 34)
            Spacer()
            CoinChip(coins: viewModel.coins)
        }
    }

    private func preview(hammerSize: CGFloat) -> some View {
        SignPanel {
            VStack(spacing: 8) {
                HammerView(style: viewModel.selected, size: hammerSize)
                    .phaseAnimator([1.0, 1.18, 1.0], trigger: viewModel.purchaseCount) { content, scale in
                        content.scaleEffect(scale)
                    } animation: { _ in .spring(response: 0.25, dampingFraction: 0.5) }
                    .id(viewModel.selected)
                    .transition(.scale.combined(with: .opacity))
                CarnivalText(viewModel.selected.name.uppercased(), size: 22)
                Button(action: viewModel.performAction) {
                    Text(viewModel.actionTitle)
                        .frame(minWidth: 150)
                }
                .buttonStyle(.candy(viewModel.isActionEnabled ? .primary : .secondary))
                .disabled(!viewModel.isActionEnabled)
                CarnivalText(viewModel.message ?? " ", size: 14, fill: Theme.gold)
                    .accessibilityHidden(viewModel.message == nil)
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: viewModel.selected)
        }
    }

    private var shelf: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 14), count: 3)
        return LazyVGrid(columns: columns, spacing: 14) {
            ForEach(viewModel.hammers) { hammer in
                ShopCard(hammer: hammer, state: viewModel.state(of: hammer), isSelected: hammer == viewModel.selected) {
                    viewModel.select(hammer)
                }
            }
        }
        .frame(maxHeight: .infinity)
    }
}

/// A hammer on the shelf with its name and price, owned or equipped badge.
private struct ShopCard: View {
    let hammer: HammerStyle
    let state: ShopItemState
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                HammerView(style: hammer, angle: 14, size: 62)
                FittingCarnivalText(hammer.name.uppercased(), size: 13)
                status
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.wood)
                    .overlay {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(isSelected ? Theme.gold : Theme.outline, lineWidth: isSelected ? 4 : Theme.outlineWidth)
                    }
                    .background { RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.outline).offset(y: 4) }
            }
            .scaleEffect(isSelected ? 1.04 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(hammer.name), \(accessibilityStatus)")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var status: some View {
        switch state {
        case .equipped:
            CarnivalText(String(localized: "EQUIPPED"), size: 12, fill: Theme.gold)
        case .owned:
            CarnivalText(String(localized: "OWNED"), size: 12, fill: Theme.cream.opacity(0.8))
        case .forSale(let price, let affordable):
            HStack(spacing: 4) {
                IconView(icon: .coin, size: 14)
                CarnivalText(HUDFormatting.score(price), size: 13, fill: affordable ? Theme.cream : Theme.warningText)
                    .monospacedDigit()
            }
        }
    }

    private var accessibilityStatus: String {
        switch state {
        case .equipped: String(localized: "equipped")
        case .owned: String(localized: "owned")
        case .forSale(let price, let affordable): affordable ? String(localized: "\(price) coins") : String(localized: "\(price) coins, not enough coins yet")
        }
    }
}

#Preview {
    ShopView(viewModel: .preview)
}
