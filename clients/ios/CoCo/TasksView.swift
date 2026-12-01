import SwiftUI

struct TasksView: View {
    @Environment(TaskStore.self) private var store
    @State private var selectedTask: UUID?

    var body: some View {
        Group {
            if store.tasks.isEmpty {
                ContentUnavailableView("All clear", systemImage: "checkmark.circle", description: Text("Your tasks will appear here."))
            } else {
                List(store.tasks) { task in
                    Button { selectedTask = task.id } label: { TaskRow(task: task) }
                        .listRowBackground(Color("Surface"))
                        .padding(.vertical, 12)
                }
                .scrollContentBackground(.hidden)
                .refreshable { store.refresh() }
            }
        }
        .background(Color("Background"))
        .toolbar { ToolbarItem(placement: .topBarTrailing) { DemoLabel() } }
        .navigationDestination(item: $selectedTask) { id in TaskDetailView(taskID: id) }
    }
}
