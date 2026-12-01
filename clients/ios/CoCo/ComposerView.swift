import SwiftUI
import UIKit

struct ComposerView: View {
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    @FocusState private var focused: Bool
    @State private var draftBeforeSpeech = ""
    let onSubmit: (UUID) -> Void

    var body: some View {
        @Bindable var store = store
        VStack(alignment: .leading, spacing: 12) {
            if let issue = speech.issue {
                VStack(alignment: .leading, spacing: 8) {
                    Label(issue, systemImage: "mic.slash")
                        .font(.callout)
                    if speech.permissionDenied {
                        HStack {
                            Button("Keep typing") { focused = true; speech.issue = nil }
                            Spacer()
                            Button("Settings") { openURL(URL(string: UIApplication.openSettingsURLString)!) }
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(16)
                .background(Color("Surface"), in: .rect(cornerRadius: 20))
                .accessibilityIdentifier("microphone-error")
            }
            VStack(spacing: 12) {
                TextField("Ask CoCo…", text: $store.draft, axis: .vertical)
                    .font(.body)
                    .lineLimit(1...6)
                    .focused($focused)
                    .padding(.horizontal, 4)
                    .accessibilityIdentifier("request-field")
                    .onChange(of: store.draft) { store.saveDraft() }
                HStack(spacing: 12) {
                    Button(action: toggleSpeech) {
                        Label(speech.isRecording ? "Stop listening" : "Dictate", systemImage: speech.isRecording ? "stop.fill" : "mic.fill")
                            .labelStyle(.iconOnly)
                            .frame(width: 44, height: 44)
                            .symbolEffect(.variableColor, isActive: speech.isRecording && !reduceMotion)
                            .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace))
                    }
                    .buttonStyle(.glass)
                    .buttonBorderShape(.circle)
                    .disabled(speech.isRequesting)
                    .accessibilityIdentifier("microphone")
                    Spacer(minLength: 8)
                    Button(action: submit) {
                        Label("Start demo", systemImage: "arrow.up")
                            .labelStyle(.titleAndIcon)
                            .font(.headline)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Color("PrimaryFill"))
                    .foregroundStyle(Color("PrimaryText"))
                    .controlSize(.large)
                    .disabled(store.draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || speech.isRequesting)
                    .accessibilityIdentifier("submit-task")
                }
            }
            .padding(16)
            .background(Color("Surface"), in: .rect(cornerRadius: 28))
        }
        .onChange(of: speech.transcript) {
            guard !speech.transcript.isEmpty else { return }
            store.draft = draftBeforeSpeech + (draftBeforeSpeech.isEmpty ? "" : " ") + speech.transcript
        }
        .sensoryFeedback(.selection, trigger: speech.isRecording)
    }

    private func toggleSpeech() {
        if speech.isRecording { speech.stop() }
        else {
            focused = false
            draftBeforeSpeech = store.draft
            Task { await speech.start() }
        }
    }

    private func submit() {
        speech.stop()
        focused = false
        if let id = store.submit() { onSubmit(id) }
    }
}
