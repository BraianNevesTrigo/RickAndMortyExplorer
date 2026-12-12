import SwiftUI

struct StatusBadge: View {
    let status: CharacterStatus

    @ScaledMetric(relativeTo: .subheadline) private var dotSize: CGFloat = 8

    var body: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(status.color)
                .frame(width: dotSize, height: dotSize)
                .accessibilityHidden(true)
            Text(status.displayName)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Status: \(status.displayName)")
    }
}
