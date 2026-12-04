import SwiftUI

struct ChatSearchView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let chatID: UUID
    @State private var query = ""
    var body: some View {
        NavigationStack {
            List {
                if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    ContentUnavailableView("Find a message", systemImage: "magnifyingglass", description: Text("Search the text in this chat."))
                } else {
                    let messages = store.conversations.first { $0.id == chatID }?.messages.filter { $0.text.localizedStandardContains(query) } ?? []
                    if messages.isEmpty { ContentUnavailableView.search(text: query) }
                    ForEach(messages.prefix(100)) { message in
                        Button {
                            store.openMessage(chatID: chatID, messageID: message.id); dismiss()
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(message.role == .user ? "You" : "CoCo").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                                Text(message.text).lineLimit(4).foregroundStyle(.primary)
                            }
                        }.buttonStyle(.plain).accessibilityIdentifier("message-search-result")
                    }
                    if messages.count > 100 { Text("Showing the first 100 matches. Narrow your search for more.").font(.footnote).foregroundStyle(.secondary) }
                }
            }
            .searchable(text: $query, prompt: "Search this chat")
            .navigationTitle("Find in chat").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } } }
        }
    }
}
