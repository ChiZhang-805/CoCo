import SwiftUI

struct TaskDetailView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reviewing = false
    @State private var cancelling = false
    let taskID: UUID

    var body: some View {
        if let task = store.tasks.first(where: { $0.id == taskID }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    VStack(alignment: .leading, spacing: 16) {
                        Image(systemName: task.status.symbol)
                            .font(.system(.largeTitle, weight: .medium))
                            .foregroundStyle(Color("AccentColor"))
                            .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace))
                            .symbolEffect(.pulse, isActive: task.status == .processing && !reduceMotion)
                            .accessibilityHidden(true)
                        Text(task.status.title)
                            .font(.system(.largeTitle, design: .rounded, weight: .bold))
                            .accessibilityIdentifier("task-status")
                        Text(task.instruction).foregroundStyle(Color("SecondaryText"))
                    }
                    .padding(.top, 20)
                    VStack(alignment: .leading, spacing: 24) {
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Pick up").font(.caption).foregroundStyle(Color("SecondaryText"))
                                Text(task.pickup).font(.headline)
                            }
                        } icon: { Image(systemName: "cup.and.saucer.fill").frame(width: 32) }
                        Divider()
                        Label {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Meet me").font(.caption).foregroundStyle(Color("SecondaryText"))
                                Text(task.destination).font(.headline)
                            }
                        } icon: { Image(systemName: "mappin.and.ellipse").frame(width: 32) }
                    }
                    .padding(24)
                    .background(Color("Surface"), in: .rect(cornerRadius: 24))
                    if task.status == .awaitingMerchant {
                        VStack(alignment: .leading, spacing: 16) {
                            Label("You confirmed", systemImage: "checkmark.circle.fill")
                            Label("Merchant confirmation pending", systemImage: "clock")
                                .foregroundStyle(Color("SecondaryText"))
                            Label("Robot feedback pending", systemImage: "antenna.radiowaves.left.and.right")
                                .foregroundStyle(Color("SecondaryText"))
                        }
                        .font(.callout)
                    }
                    DisclosureGroup("Task details") {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Simulation · \(task.id.uuidString)")
                                .font(.caption.monospaced())
                                .textSelection(.enabled)
                                .accessibilityIdentifier("task-identity")
                            Text(task.createdAt, format: .dateTime.month().day().hour().minute())
                                .font(.caption)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 8)
                    }
                    .font(.subheadline)
                }
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(24)
            }
            .background(Color("Background"))
            .navigationTitle("Milk tea pickup")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu("Task actions", systemImage: "ellipsis") {
                        Button("Refresh", systemImage: "arrow.clockwise", action: store.refresh)
                        if task.status != .cancelled {
                            Button("Cancel demo", systemImage: "xmark", role: .destructive) { cancelling = true }
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    DemoLabel()
                    if task.status == .awaitingApproval {
                        Button("Review order") { reviewing = true }
                            .font(.headline)
                            .buttonStyle(.glassProminent)
                            .tint(Color("PrimaryFill"))
                            .foregroundStyle(Color("PrimaryText"))
                            .controlSize(.extraLarge)
                            .accessibilityIdentifier("review-order")
                    }
                }
                .padding(16)
            }
            .sheet(isPresented: $reviewing) { OrderReviewView(task: task) }
            .confirmationDialog("Cancel this demo task?", isPresented: $cancelling, titleVisibility: .visible) {
                Button("Cancel demo", role: .destructive) { store.cancel(id: taskID) }
                Button("Keep task", role: .cancel) { }
            }
            .task(id: task.status) {
                guard task.status == .processing else { return }
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                store.refresh()
            }
            .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: task.status)
            .sensoryFeedback(.success, trigger: task.status == .awaitingMerchant)
        } else {
            ContentUnavailableView("Task unavailable", systemImage: "tray")
        }
    }
}
