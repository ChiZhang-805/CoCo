import SwiftUI

struct VoiceSettingsView: View {
    @AppStorage("coco.readingSpeed") private var speed = "Natural"
    @AppStorage("coco.dictationLanguage") private var language = "System"
    var body: some View {
        Form {
            Section {
                Picker("Reading speed", selection: $speed) {
                    ForEach(["Slower", "Natural", "Faster"], id: \.self) { Text($0) }
                }.pickerStyle(.inline)
            } footer: { Text("Applies when you start reading a message. Pause or stop above the message box.") }
            Section {
                Picker("Dictation language", selection: $language) {
                    Text("System").tag("System")
                    Text("English").tag("en-US")
                    Text("Mandarin Chinese").tag("zh-CN")
                }
            } footer: { Text("Dictation inserts text into your draft for review. Availability depends on Apple’s speech service and your device.") }
        }
        .navigationTitle("Voice & reading").navigationBarTitleDisplayMode(.inline)
    }
}
