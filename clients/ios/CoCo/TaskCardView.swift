import SwiftUI

struct TaskCardView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var reviewing = false
    @State private var cancelling = false
    let task: TaskRecord

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                Image(systemName: "cup.and.saucer.fill").foregroundStyle(Color("AccentColor")).accessibilityHidden(true)
                Text(task.title).font(.headline)
                Spacer(minLength: 4)
                Menu {
                    Button("Refresh", systemImage: "arrow.clockwise", action: store.refresh)
                    if task.status != .cancelled {
                        Button("Cancel Demo…", systemImage: "xmark", role: .destructive) { cancelling = true }
                    }
                } label: {
                    Label("Task actions", systemImage: "ellipsis").labelStyle(.iconOnly).frame(width: 44, height: 44)
                }
                .accessibilityIdentifier("task-actions")
                .padding(.top, -12).padding(.trailing, -8)
            }
            Text(task.status.title).font(.subheadline.weight(.semibold))
                .foregroundStyle(Color("AccentColor"))
                .accessibilityIdentifier("task-status")
            Label("Student Center → Library entrance", systemImage: "mappin.and.ellipse")
                .font(.subheadline).foregroundStyle(Color("SecondaryText"))
            if task.status != .cancelled {
                VStack(alignment: .leading, spacing: 10) {
                    step(task.status == .processing ? "Preparing plan" : "Plan ready", symbol: task.status == .processing ? "circle.dotted" : "checkmark.circle.fill", active: task.status == .processing)
                    step(task.confirmedAt == nil ? "Your approval" : "You confirmed", symbol: task.confirmedAt == nil ? "circle" : "checkmark.circle.fill", active: task.status == .awaitingApproval)
                    step("Merchant confirmation pending", symbol: "clock", active: task.status == .awaitingMerchant)
                    step("Robot feedback pending", symbol: "circle", active: false)
                }
            }
            if task.status == .awaitingApproval {
                Button { reviewing = true } label: {
                    Text("Review order").font(.subheadline.weight(.semibold)).frame(maxWidth: .infinity, minHeight: 30)
                }
                .buttonStyle(.glassProminent)
                .tint(Color("PrimaryFill")).foregroundStyle(Color("PrimaryText"))
                .accessibilityIdentifier("review-order")
            }
            DisclosureGroup {
                Text("Simulation · \(task.id.uuidString)")
                    .font(.caption.monospaced()).textSelection(.enabled)
                    .accessibilityIdentifier("task-identity")
                    .padding(.top, 8)
            } label: {
                Text("Task details").frame(minHeight: 44)
            }
            .font(.caption).foregroundStyle(Color("SecondaryText"))
        }
        .padding(16)
        .background(Color("Surface"), in: .rect(cornerRadius: 20))
        .sheet(isPresented: $reviewing) { OrderReviewView(task: task) }
        .confirmationDialog("Cancel this demo task?", isPresented: $cancelling, titleVisibility: .visible) {
            Button("Cancel demo", role: .destructive) { store.cancel(id: task.id) }
        }
        .task(id: task.status) {
            guard task.status == .processing else { return }
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
            store.refresh()
        }
        .animation(reduceMotion ? nil : .smooth(duration: 0.22), value: task.status)
        .sensoryFeedback(.success, trigger: task.status == .awaitingMerchant)
    }

    private func step(_ title: String, symbol: String, active: Bool) -> some View {
        Label {
            Text(title).fixedSize(horizontal: false, vertical: true)
        } icon: {
            Image(systemName: symbol)
        }
            .font(.footnote)
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(active ? Color("AccentColor") : Color("SecondaryText"))
            .symbolEffect(.pulse, isActive: active && task.status == .processing && !reduceMotion)
    }
}
