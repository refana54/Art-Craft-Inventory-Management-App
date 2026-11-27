import SwiftUI

/// Rich thumbnail tile used across Dashboard, Inventory Management, and Stock Management.
struct ProductThumbnailView: View {
    let supply: Supply
    @ScaledMetric private var side: CGFloat

    init(supply: Supply, size: CGFloat = 52) {
        self.supply = supply
        _side = ScaledMetric(wrappedValue: size)
    }

    private var swatchColor: Color {
        Color(hex: supply.swatchHex)
    }

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: side * 0.28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            supply.category.tint.opacity(0.18),
                            Theme.lavenderSurface
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .overlay {
                    RoundedRectangle(cornerRadius: side * 0.28, style: .continuous)
                        .strokeBorder(supply.category.tint.opacity(0.22), lineWidth: 1)
                }

            Image(systemName: supply.thumbnailSymbol)
                .font(.system(size: side * 0.40, weight: .semibold))
                .foregroundStyle(supply.category.tint)
                .frame(width: side, height: side)

            Circle()
                .fill(swatchColor)
                .frame(width: side * 0.26, height: side * 0.26)
                .overlay {
                    Circle().strokeBorder(Color.white, lineWidth: 1.5)
                }
                .offset(x: 2, y: 2)
        }
        .frame(width: side, height: side)
        .accessibilityHidden(true)
    }
}

#Preview {
    HStack(spacing: 12) {
        ForEach(SampleData.supplies.prefix(5)) { supply in
            ProductThumbnailView(supply: supply)
        }
    }
    .padding()
    .background(Theme.screenBackground)
}
