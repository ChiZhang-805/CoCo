import SwiftUI

struct ChatMessageView: View {
    @Environment(TaskStore.self) private var store
    @ScaledMetric(relativeTo: .body) private var textSize = 16.0
    let message: ChatMessage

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
                if !message.text.isEmpty {
                    Text(message.text).font(.system(size: textSize)).textSelection(.enabled)
                        .fixedSize(horizontal: false, vertical: true)
                }
                ForEach(message.attachments) { file in AttachmentChip(file: file) }
                if let id = message.taskID, let task = store.tasks.first(where: { $0.id == id }) {
                    TaskCardView(task: task)
                }
            }
            .padding(message.role == .user ? 14 : 0)
            .background(message.role == .user ? Color("Surface") : Color.clear, in: .rect(cornerRadius: 22))
            if message.role == .assistant { Spacer(minLength: 0) }
        }
        .frame(maxWidth: .infinity, alignment: message.role == .user ? .trailing : .leading)
    }
}
