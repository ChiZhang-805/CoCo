import SwiftUI

struct SidebarView: View {
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @State private var query = ""
    @State private var tasksOnly = false
    let close: () -> Void
    let openSettings: () -> Void
    let openDevice: () -> Void

    private var chats: [Conversation] {
        store.conversations.filter { chat in
            !chat.isEmpty && (!tasksOnly || !chat.taskIDs.isEmpty) && (query.isEmpty ||
                chat.title.localizedStandardContains(query) || chat.draft.localizedStandardContains(query) || chat.attachments.contains { $0.name.localizedStandardContains(query) } || chat.messages.contains { $0.text.localizedStandardContains(query) || $0.attachments.contains { $0.name.localizedStandardContains(query) } })
        }.sorted { $0.updatedAt > $1.updatedAt }
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Text("CoCo").font(.system(.title2, design: .rounded, weight: .bold))
                Spacer()
                Button(action: close) {
                    Label("Close sidebar", systemImage: "xmark")
                        .labelStyle(.iconOnly).font(.system(size: 16, weight: .semibold)).frame(width: 30, height: 30)
                }
                .buttonStyle(.glass).buttonBorderShape(.circle)
            }
            .padding(.horizontal, 20)
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass").accessibilityHidden(true)
                TextField("Search chats", text: $query).font(.callout).frame(minHeight: 44).accessibilityIdentifier("search-chats")
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Label("Clear search", systemImage: "xmark.circle.fill").labelStyle(.iconOnly).frame(width: 44, height: 44)
                    }
                }
            }
            .foregroundStyle(Color("SecondaryText"))
            .padding(.horizontal, 12).background(Color("Surface"), in: .rect(cornerRadius: 14))
            .padding(.horizontal, 16)
            List {
                Section {
                    Button("New chat", systemImage: "square.and.pencil") { speech.stop(); store.newChat(); close() }
                        .accessibilityIdentifier("new-chat")
                    Button(tasksOnly ? "All chats" : "Tasks", systemImage: tasksOnly ? "bubble.left.and.bubble.right" : "checklist") { tasksOnly.toggle() }
                        .accessibilityIdentifier("filter-tasks")
                    Button("Your CoCo", systemImage: "airplane", action: openDevice)
                }
                if !chats.filter(\.isPinned).isEmpty { section("Pinned", chats: chats.filter(\.isPinned)) }
                section(tasksOnly ? "Task conversations" : "Recent", chats: chats.filter { !$0.isPinned })
                if chats.isEmpty {
                    Text(query.isEmpty ? "Your chats will appear here." : "No matching chats.")
                        .foregroundStyle(Color("SecondaryText")).font(.footnote).listRowSeparator(.hidden)
                }
                Section {
                    Button("Settings", systemImage: "gearshape", action: openSettings)
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .font(.callout)
            Text("On this iPhone · Demo").font(.caption).foregroundStyle(Color("SecondaryText")).padding(.bottom, 12)
        }
        .padding(.top, 8)
        .accessibilityElement(children: .contain)
    }

    private func section(_ title: String, chats: [Conversation]) -> some View {
        Section(title) {
            ForEach(chats) { chat in
                Button {
                    speech.stop(); store.selectChat(chat.id); close()
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: chat.taskIDs.isEmpty ? "bubble.left" : "checklist")
                            .foregroundStyle(Color("SecondaryText")).accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(chat.title == "New chat" && !chat.draft.isEmpty ? String(chat.draft.prefix(48)) : chat.title).font(.callout).foregroundStyle(.primary).lineLimit(2)
                            if let task = store.tasks.first(where: { chat.taskIDs.contains($0.id) }) {
                                Text(task.status.title).font(.caption).foregroundStyle(Color("SecondaryText"))
                            } else if !chat.draft.isEmpty || !chat.attachments.isEmpty {
                                Text("Draft").font(.caption).foregroundStyle(Color("SecondaryText"))
                            }
                        }
                        Spacer(minLength: 0)
                        if chat.id == store.selectedChatID { Image(systemName: "checkmark").foregroundStyle(Color("AccentColor")) }
                    }
                    .padding(.vertical, 6)
                }
                .listRowBackground(chat.id == store.selectedChatID ? Color("Surface") : Color.clear)
                .listRowSeparator(.hidden)
                .accessibilityIdentifier("chat-\(chat.id.uuidString)")
            }
        }
    }
}
