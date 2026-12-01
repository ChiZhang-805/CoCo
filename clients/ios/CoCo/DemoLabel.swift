import SwiftUI

struct DemoLabel: View {
    var body: some View {
        Label("Demo", systemImage: "play.circle")
            .labelStyle(.titleAndIcon)
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color("SecondaryText"))
            .accessibilityLabel("Simulation mode")
    }
}
