import SwiftUI

struct MessageReaderView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(ReadingController.self) private var reading
    @Environment(SpeechInput.self) private var speech
    let message: ChatMessage
    @State private var plain = false
    @State private var copied = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(message.role == .user ? "You" : "CoCo")
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                    if message.generationState == "streaming" {
                        Text("Reply in progress").font(.caption).foregroundStyle(.secondary)
                    } else if ["stopped", "failed"].contains(message.generationState ?? "") {
                        Text("Partial reply").font(.caption).foregroundStyle(.secondary)
                    }
                    if plain {
                        Text(message.text).font(.body).textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .accessibilityIdentifier("reader-original")
                    } else { MarkdownMessageView(text: message.text) }
                }.padding(20).frame(maxWidth: 720, alignment: .leading).frame(maxWidth: .infinity)
            }
            .background(Color("Background"))
            .navigationTitle("Read message").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                ToolbarItem(placement: .primaryAction) {
                    Menu("Reading options", systemImage: "ellipsis") {
                        Toggle("Original text", isOn: $plain)
                        Button(copied ? "Copied" : "Copy text", systemImage: copied ? "checkmark" : "doc.on.doc") {
                            UIPasteboard.general.string = message.text; copied = true
                        }
                        ShareLink(item: message.text) { Label("Share text", systemImage: "square.and.arrow.up") }
                        Button(reading.messageID == message.id ? "Stop reading" : "Read aloud", systemImage: "speaker.wave.2") {
                            if reading.messageID == message.id { reading.stop() }
                            else { speech.stop(); reading.read(message) }
                        }
                    }.accessibilityIdentifier("reader-options")
                }
            }
        }
    }
}
