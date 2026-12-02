import SwiftUI

struct SidebarView: View {
    @Environment(TaskStore.self) private var store
    @Environment(SpeechInput.self) private var speech
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var query = ""
    @State private var tasksOnly = false
    @State private var archivedOnly = false
    @State private var projectID: UUID?
    let close: () -> Void
    let openSettings: () -> Void
    let openLibrary: () -> Void
    let openDevice: () -> Void

    private var chats: [Conversation] {
        store.conversations.filter { chat in
            !chat.isEmpty && ((chat.archivedAt != nil) == archivedOnly) && (projectID == nil || chat.projectID == projectID) && (!tasksOnly || !chat.taskIDs.isEmpty) && (query.isEmpty ||
                chat.title.localizedStandardContains(query) || chat.draft.localizedStandardContains(query) || chat.attachments.contains { $0.name.localizedStandardContains(query) } || chat.messages.contains { $0.text.localizedStandardContains(query) || $0.attachments.contains { $0.name.localizedStandardContains(query) } })
        }.sorted { $0.updatedAt > $1.updatedAt }
    }

    var body: some View {
        let visible = chats
        let unpinned = visible.filter { !$0.isPinned }
        let headingLayout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout())
        VStack(spacing: 0) {
            header
            search
                .padding(.horizontal, 20)
                .padding(.top, 8)
            headingLayout {
                Text(tasksOnly ? "Task chats" : "Chats")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color("SecondaryText"))
                    .accessibilityAddTraits(.isHeader)
                if !typeSize.isAccessibilitySize { Spacer(minLength: 8) }
                Button {
                    tasksOnly.toggle()
                } label: {
                    Label(tasksOnly ? "All chats" : "Tasks", systemImage: tasksOnly ? "bubble.left.and.bubble.right" : "checklist")
                        .font(.footnote.weight(.medium))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 44)
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color("AccentColor"))
                .accessibilityIdentifier("filter-tasks")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, 28)
            .padding(.trailing, 18)
            .padding(.top, 8)
            Menu {
                Button(archivedOnly ? "Show active chats" : "Show archived chats", systemImage: "archivebox") { archivedOnly.toggle() }
                Divider()
                Button("All projects") { projectID = nil }
                ForEach(store.projects) { project in Button(project.name) { projectID = project.id } }
            } label: {
                HStack {
                    Text(archivedOnly ? "Archived" : (store.projects.first { $0.id == projectID }?.name ?? "All projects"))
                    Image(systemName: "chevron.down")
                    Spacer()
                }.font(.caption).foregroundStyle(Color("SecondaryText")).frame(minHeight: 44).padding(.horizontal, 28)
            }
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 4) {
                    historySection("Pinned", chats: visible.filter(\.isPinned))
                    if query.isEmpty {
                        historySection("Today", chats: unpinned.filter { Calendar.current.isDateInToday($0.updatedAt) })
                        historySection("Yesterday", chats: unpinned.filter { Calendar.current.isDateInYesterday($0.updatedAt) })
                        historySection("Earlier", chats: unpinned.filter {
                            !Calendar.current.isDateInToday($0.updatedAt) && !Calendar.current.isDateInYesterday($0.updatedAt)
                        })
                    } else {
                        historySection("Results", chats: unpinned)
                    }
                    if visible.isEmpty {
                        Text(query.isEmpty ? "Your chats will appear here." : "No matching chats.")
                            .font(.callout)
                            .foregroundStyle(Color("SecondaryText"))
                            .padding(12)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
            }
            .scrollDismissesKeyboard(.interactively)
            .accessibilityIdentifier("sidebar-history")
            footer
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .contain)
    }

    private var header: some View {
        HStack(spacing: 4) {
            Text("CoCo")
                .font(.system(.title3, design: .rounded, weight: .bold))
                .padding(.leading, 8)
            Spacer(minLength: 4)
            Button(action: close) {
                Label("Close sidebar", systemImage: "sidebar.left")
                    .labelStyle(.iconOnly)
                    .font(.system(size: 19, weight: .regular))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .foregroundStyle(Color("SecondaryText"))
            Button {
                speech.stop(); store.newChat(); close()
            } label: {
                Label("New chat", systemImage: "square.and.pencil")
                    .labelStyle(.iconOnly)
                    .font(.system(size: 21, weight: .regular))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .foregroundStyle(Color("AccentColor"))
            .accessibilityIdentifier("new-chat")
        }
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }

    private var search: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 16))
                .accessibilityHidden(true)
            TextField("Search chats", text: $query, prompt: Text("Search chats").foregroundStyle(Color("SecondaryText")))
                .font(.callout)
                .foregroundStyle(.primary)
                .frame(minHeight: 44)
                .submitLabel(.search)
                .autocorrectionDisabled()
                .accessibilityIdentifier("search-chats")
            if !query.isEmpty {
                Button { query = "" } label: {
                    Label("Clear search", systemImage: "xmark.circle.fill")
                        .labelStyle(.iconOnly).frame(width: 44, height: 44)
                }
            }
        }
        .foregroundStyle(Color("SecondaryText"))
        .padding(.leading, 12)
        .padding(.trailing, query.isEmpty ? 12 : 0)
        .background(Color("Surface"), in: .rect(cornerRadius: 12))
    }

    @ViewBuilder
    private func historySection(_ title: String, chats: [Conversation]) -> some View {
        if !chats.isEmpty {
            Text(title)
                .font(.caption.weight(.medium))
                .foregroundStyle(Color("SecondaryText"))
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 4)
                .accessibilityAddTraits(.isHeader)
            ForEach(chats) { chat in
                Button {
                    speech.stop(); store.selectChat(chat.id); close()
                } label: {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(chat.title == "New chat" && !chat.draft.isEmpty ? String(chat.draft.prefix(48)) : chat.title)
                            .font(.callout.weight(chat.id == store.selectedChatID ? .semibold : .regular))
                            .foregroundStyle(.primary)
                            .lineLimit(typeSize.isAccessibilitySize ? nil : 2)
                        if let task = store.tasks.first(where: { chat.taskIDs.contains($0.id) }) {
                            HStack(spacing: 6) {
                                if task.status == .processing { ActivityDots() }
                                else { Image(systemName: "checklist").accessibilityHidden(true) }
                                Text(task.status.title)
                            }
                                .font(.caption)
                                .foregroundStyle(Color("SecondaryText"))
                        } else if !chat.draft.isEmpty || !chat.attachments.isEmpty {
                            Text("Draft").font(.caption).foregroundStyle(Color("SecondaryText"))
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .frame(minHeight: 48)
                    .background(chat.id == store.selectedChatID ? Color("Surface") : Color.clear, in: .rect(cornerRadius: 12))
                    .contentShape(.rect)
                }
                .accessibilityAddTraits(chat.id == store.selectedChatID ? .isSelected : [])
                .accessibilityIdentifier("chat-\(chat.id.uuidString)")
            }
        }
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 8) {
            Divider()
            Button("Library", systemImage: "books.vertical", action: openLibrary)
                .font(.callout).frame(minHeight: 44).accessibilityIdentifier("open-library")
            HStack(spacing: 8) {
                Button(action: openDevice) {
                    HStack(spacing: 12) {
                        Image(systemName: "dot.radiowaves.left.and.right")
                            .font(.system(size: 19))
                            .foregroundStyle(Color("SecondaryText"))
                            .frame(width: 24)
                            .accessibilityHidden(true)
                        Text("Your CoCo").font(.callout)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44)
                    .contentShape(.rect)
                }
                .foregroundStyle(.primary)
                Button(action: openSettings) {
                    Label("Settings", systemImage: "gearshape")
                        .labelStyle(.iconOnly)
                        .font(.system(size: 19))
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .foregroundStyle(Color("SecondaryText"))
                .accessibilityIdentifier("sidebar-settings")
            }
            Text("On this iPhone · Demo")
                .font(.caption2)
                .foregroundStyle(Color("SecondaryText"))
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 12)
    }
}
