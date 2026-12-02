import SwiftUI
import UIKit

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Button("Microphone & speech", systemImage: "mic") {
                        openURL(URL(string: UIApplication.openSettingsURLString)!)
                    }
                    LabeledContent("Appearance", value: "System")
                    LabeledContent("Text size", value: "System")
                }
                Section("About") {
                    LabeledContent("Mode", value: "Local demo")
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")
                    NavigationLink("Open-source licenses") { LicensesView() }
                    Link("Source & license", destination: URL(string: "https://github.com/ChiZhang-805/CoCo")!)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } } }
        }
    }
}
