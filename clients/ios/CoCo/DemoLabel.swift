import SwiftUI

struct DemoLabel: View {
    var body: some View {
        Label("Demo", systemImage: "play.circle")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityLabel("Simulation mode")
    }
}
