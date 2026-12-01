import SwiftUI

struct AskView: View {
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var selectedTask: UUID?

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                if !typeSize.isAccessibilitySize {
                    RobotArtwork(listening: speech.isRecording)
                        .frame(maxHeight: 245)
                        .padding(.top, 24)
                    Text(speech.isRecording ? "I’m listening" : "What’s next?")
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                        .contentTransition(.opacity)
                }
                if let task = store.activeTask {
                    Button { selectedTask = task.id } label: {
                        TaskRow(task: task)
                            .padding(20)
                            .background(Color("Surface"), in: .rect(cornerRadius: 24))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("current-task")
                } else if !typeSize.isAccessibilitySize || store.draft.isEmpty {
                    Button("Milk tea pickup", systemImage: "cup.and.saucer.fill", action: store.useSample)
                        .buttonStyle(.glass)
                        .controlSize(.large)
                        .accessibilityIdentifier("sample-task")
                }
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Color("Background"))
        .safeAreaInset(edge: .bottom) {
            ComposerView { id in selectedTask = id }
                .frame(maxWidth: 600)
                .padding(.horizontal, 16)
                .padding(.bottom, 12)
        }
        .navigationDestination(item: $selectedTask) { id in TaskDetailView(taskID: id) }
        .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: speech.isRecording)
    }
}
