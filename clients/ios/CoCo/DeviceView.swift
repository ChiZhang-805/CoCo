import SwiftUI

struct DeviceView: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var detailsPresented = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                RobotArtwork().frame(maxHeight: 180).padding(.top, 32)
                Text("Ready when you are")
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .multilineTextAlignment(.center)
                Label("No robot connected", systemImage: "antenna.radiowaves.left.and.right.slash")
                    .font(.callout)
                    .foregroundStyle(Color("SecondaryText"))
                Button("Connection details", systemImage: "info.circle") { detailsPresented = true }
                    .buttonStyle(.glass)
                    .controlSize(.large)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
        }
        .background(Color("Background"))
        .sheet(isPresented: $detailsPresented) {
            NavigationStack {
                Form {
                    LabeledContent("Robot", value: "Not connected")
                    LabeledContent("Robot tasks", value: "Unavailable")
                    Text("Robot pairing will become available with the CoCo device service.")
                        .foregroundStyle(Color("SecondaryText"))
                }
                .navigationTitle("Connection")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { detailsPresented = false } } }
            }
            .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        }
    }
}
