import SwiftUI

struct ChatOutlineView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    let chatID: UUID
    @State private var scope = "Questions"
    @State private var query = ""
    private let scopes = ["Questions", "Saved", "All"]
    private var messages: [ChatMessage] {
        (store.conversations.first { $0.id == chatID }?.messages ?? []).filter {
            (scope == "All" || (scope == "Questions" && $0.role == .user) || (scope == "Saved" && $0.isSaved == true)) &&
            (query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || $0.text.localizedStandardContains(query))
        }
    }
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if typeSize.isAccessibilitySize {
                    Picker("Show messages", selection: $scope) { ForEach(scopes, id: \.self) { Text($0) } }.pickerStyle(.menu)
                } else {
                    Picker("Show messages", selection: $scope) { ForEach(scopes, id: \.self) { Text($0) } }
                        .pickerStyle(.segmented).padding(.horizontal)
                }
                List {
                    if messages.isEmpty { ContentUnavailableView("No messages here", systemImage: "text.alignleft", description: Text("Choose another filter or search term.")) }
                    ForEach(messages) { message in
                        Button {
                            store.openMessage(chatID: chatID, messageID: message.id); dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(message.role == .user ? "You" : "CoCo").font(.caption.weight(.semibold))
                                    Spacer()
                                    if message.isSaved == true { Image(systemName: "bookmark.fill").accessibilityLabel("Saved") }
                                    Text(message.createdAt, style: .time).font(.caption)
                                }.foregroundStyle(.secondary)
                                Text(message.text.isEmpty ? "Attachment" : String(message.text.prefix(220)))
                                    .lineLimit(4).foregroundStyle(.primary)
                                if !message.attachments.isEmpty { Label("\(message.attachments.count) files", systemImage: "paperclip").font(.caption).foregroundStyle(.secondary) }
                            }.padding(.vertical, 4)
                        }.buttonStyle(.plain).accessibilityIdentifier("outline-message-\(message.id.uuidString)")
                    }
                }.scrollContentBackground(.hidden)
            }
            .background(Color("Background"))
            .searchable(text: $query, prompt: "Search outline")
            .navigationTitle("Chat outline").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }
}
