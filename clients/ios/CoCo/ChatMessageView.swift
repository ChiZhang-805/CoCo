import SwiftUI

struct ChatMessageView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .body) private var textSize = 16.0
    let message: ChatMessage

    private var task: TaskRecord? { store.tasks.first { $0.id == message.taskID } }

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if message.role == .user { Spacer(minLength: 40) }
            VStack(alignment: .leading, spacing: 12) {
                if message.role == .assistant {
                    HStack(spacing: 6) {
                        Image(systemName: "sparkle").foregroundStyle(Color("AccentColor")).accessibilityHidden(true)
                        Text("CoCo").font(.subheadline.weight(.semibold))
                        Text("Demo").font(.caption).foregroundStyle(Color("SecondaryText"))
                    }
                }
                if task?.status != .processing && !message.text.isEmpty {
                    Text(task?.status == .cancelled ? "Demo stopped. Nothing was ordered." : message.text).font(.system(size: textSize)).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(message.attachments) { file in AttachmentChip(file: file) }
                if let task {
                    if task.status == .processing { PreparationView(task: task) }
                    else { TaskCardView(task: task) }
                }
            }
            .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: task?.status)
            .padding(message.role == .user ? 14 : 0)
            .background(message.role == .user ? Color("Surface") : Color.clear, in: .rect(cornerRadius: 22))
            if message.role == .assistant { Spacer(minLength: 0) }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
    }
}
