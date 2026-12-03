import SwiftUI

struct LibraryView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var section = "Saved"
    @State private var query = ""
    @State private var editingPrompt: SavedPrompt?
    @State private var editingProject: ChatProject?
    @State private var addingFollowUp = false
    @State private var editingFollowUp: FollowUp?
    @State private var calendarItem: FollowUp?
    @State private var fillingPrompt: SavedPrompt?
    @State private var templateChatID: UUID?
    @State private var promptIssue: String?
    @State private var agendaScope = FollowUpAgenda.Scope.all
    private let sections = ["Saved", "Tasks", "Prompts", "Projects"]

    init(initialSection: String = "Saved") { _section = State(initialValue: initialSection) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if typeSize.isAccessibilitySize {
                    Picker("Library section", selection: $section) { ForEach(sections, id: \.self) { Text($0) } }.pickerStyle(.menu)
                } else {
                    Picker("Library section", selection: $section) { ForEach(sections, id: \.self) { Text($0) } }
                        .pickerStyle(.segmented).padding(.horizontal).padding(.bottom, 8)
                }
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    List {
                        switch section {
                        case "Saved": savedMessages
                        case "Tasks": followUps(now: context.date)
                        case "Prompts": prompts
                        default: projects
                        }
                    }.listStyle(.insetGrouped).scrollContentBackground(.hidden)
                }
            }
            .background(Color("Background"))

            .searchable(text: $query, prompt: "Search library")
            .navigationTitle("Library").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                if section != "Saved" {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Add \(section)", systemImage: "plus") {
                            switch section {
                            case "Tasks": addingFollowUp = true
                            case "Prompts": editingPrompt = SavedPrompt(title: "", text: "")
                            default: editingProject = ChatProject(name: "", instructions: "")
                            }
                        }.accessibilityIdentifier("library-add")
                    }
                }
            }
            .alert("Couldn’t use shortcut", isPresented: Binding(get: { promptIssue != nil }, set: { if !$0 { promptIssue = nil } })) { Button("OK") { promptIssue = nil } } message: { Text(promptIssue ?? "") }
            .sheet(item: $fillingPrompt) { prompt in
                PromptFillView(prompt: prompt, chatID: templateChatID ?? store.selectedChatID, inserted: { dismiss() })
            }
            .sheet(item: $editingPrompt) { PromptEditor(prompt: $0) }
            .sheet(item: $editingProject) { ProjectEditor(project: $0) }
            .sheet(isPresented: $addingFollowUp) { FollowUpEditor() }
            .sheet(item: $editingFollowUp) { FollowUpEditor(existing: $0) }
            .sheet(item: $calendarItem) { CalendarEventView(item: $0).ignoresSafeArea() }
        }
    }

    @ViewBuilder private var savedMessages: some View {
        let chats = store.conversations.filter { chat in chat.messages.contains { $0.isSaved == true && matches($0.text) } }
        if chats.isEmpty { ContentUnavailableView("No saved messages", systemImage: "bookmark", description: Text("Save a message from its menu to find it here.")) }
        ForEach(chats) { chat in
            Section(chat.title) {
                ForEach(chat.messages.filter { $0.isSaved == true && matches($0.text) }) { message in
                    Button {
                        store.openMessage(chatID: chat.id, messageID: message.id); dismiss()
                    } label: { Text(message.text).lineLimit(4).foregroundStyle(.primary) }
                    .accessibilityIdentifier("saved-message")
                }
            }
        }
    }

    @ViewBuilder private func followUps(now: Date) -> some View {
        Section {
            Picker("Show tasks", selection: $agendaScope) {
                ForEach(FollowUpAgenda.Scope.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.accessibilityIdentifier("agenda-filter")
        }
        let groups = FollowUpAgenda.groups(store.followUps.filter { matches($0.title) }, scope: agendaScope, now: now)
        if groups.isEmpty { ContentUnavailableView("Nothing here yet", systemImage: "checklist", description: Text(agendaScope == .today ? "No overdue or scheduled tasks today. Unscheduled tasks are in Anytime under All or Open." : "Add a follow-up or change the filter.")) }
        ForEach(groups) { group in
            Section(group.title) { ForEach(group.items) { item in followUpRow(item) } }
        }
    }

    private func followUpRow(_ item: FollowUp) -> some View {
            HStack(spacing: 8) {
                Button(item.completedAt == nil ? "Complete follow-up" : "Reopen follow-up", systemImage: item.completedAt == nil ? "circle" : "checkmark.circle.fill") {
                    store.toggleFollowUp(item)
                }.labelStyle(.iconOnly).buttonStyle(.plain).frame(width: 44, height: 44)
                    .accessibilityIdentifier("complete-followup")
                Button {
                    store.openMessage(chatID: item.chatID, messageID: item.messageID); dismiss()
                } label: {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title).strikethrough(item.completedAt != nil).foregroundStyle(.primary)
                        if let date = item.dueDate {
                            Label { Text(date, format: .dateTime.month(.abbreviated).day().hour().minute()) }
                            icon: { Image(systemName: item.reminderScheduled ? "bell" : "calendar") }
                            .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }.buttonStyle(.plain)
                Spacer(minLength: 0)
                Menu("Follow-up options", systemImage: "ellipsis") {
                    Button("Edit follow-up", systemImage: "pencil") { editingFollowUp = item }
                    Button("Add to Calendar…", systemImage: "calendar.badge.plus") { calendarItem = item }
                    Button("Delete", systemImage: "trash", role: .destructive) { store.deleteFollowUp(item) }
                }.labelStyle(.iconOnly).frame(width: 44, height: 44).accessibilityIdentifier("followup-options")
            }
            .swipeActions { Button("Delete", role: .destructive) { store.deleteFollowUp(item) } }
    }

    @ViewBuilder private var prompts: some View {
        ForEach(store.prompts.filter { matches($0.title + " " + $0.text) }) { prompt in
            HStack {
                Button {
                    do {
                        let template = try PromptTemplate(prompt.text)
                        if !template.fields.isEmpty { templateChatID = store.selectedChatID; fillingPrompt = prompt }
                        else if store.insertText(prompt.text) { dismiss() }
                        else { promptIssue = store.errorMessage; store.errorMessage = nil }
                    } catch { promptIssue = error.localizedDescription }
                } label: {
                    Label(prompt.title, systemImage: "text.bubble").foregroundStyle(.primary).frame(minHeight: 44)
                }.buttonStyle(.plain)
                Spacer()
                Menu("Prompt options", systemImage: "ellipsis") {
                    Button("Edit", systemImage: "pencil") { editingPrompt = prompt }
                    Button("Delete", systemImage: "trash", role: .destructive) { store.deletePrompt(prompt) }
                }.labelStyle(.iconOnly).frame(width: 44, height: 44)
            }
        }
    }

    @ViewBuilder private var projects: some View {
        if store.projects.isEmpty { ContentUnavailableView("Keep chats together", systemImage: "folder", description: Text("Give a project its own instructions and related chats.")) }
        ForEach(store.projects.filter { matches($0.name) }) { project in
            Button { editingProject = project } label: {
                HStack {
                    Label(project.name, systemImage: "folder").foregroundStyle(.primary)
                    Spacer()
                    Text(store.conversations.count(where: { $0.projectID == project.id }), format: .number).foregroundStyle(.secondary)
                }
            }.contextMenu {
                Button("Use for this chat", systemImage: "folder.badge.plus") { store.assignProject(project.id); dismiss() }
                Button("Delete project", systemImage: "trash", role: .destructive) { store.deleteProject(project) }
            }
        }
    }

    private func matches(_ text: String) -> Bool { query.isEmpty || text.localizedStandardContains(query) }
}
