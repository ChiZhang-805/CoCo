import SwiftUI

struct OrderReviewView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    let task: TaskRecord

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Image(systemName: "cup.and.saucer.fill")
                        .font(.system(.largeTitle, weight: .medium))
                        .foregroundStyle(Color("AccentColor"))
                        .accessibilityHidden(true)
                    Text("Boba milk tea")
                        .font(.system(.title2, design: .rounded, weight: .bold))
                    Text("1 drink · Regular").foregroundStyle(Color("SecondaryText"))
                    Divider()
                    detail("Pick up", value: task.pickup)
                    detail("Meet me", value: task.destination)
                    Divider()
                    if typeSize.isAccessibilitySize {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Demo total").font(.caption).foregroundStyle(Color("SecondaryText"))
                            total
                        }
                    } else {
                        LabeledContent("Demo total") { total }
                    }
                    Text("Simulated order. Payment takes place in the merchant’s app.")
                        .font(.footnote)
                        .foregroundStyle(Color("SecondaryText"))
                }
                .padding(24)
            }
            .accessibilityIdentifier("order-scroll")
            .background(Color("Background"))
            .safeAreaInset(edge: .bottom) {
                VStack {
                    Button("Confirm demo order", action: confirm)
                        .font(.headline)
                        .buttonStyle(.glassProminent)
                        .tint(Color("PrimaryFill"))
                        .foregroundStyle(Color("PrimaryText"))
                        .controlSize(.extraLarge)
                        .accessibilityIdentifier("confirm-order")
                }
                .frame(maxWidth: .infinity)
                .padding(24)
                .background(Color("Background"))
            }
            .navigationTitle("Review order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { DemoLabel() }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
    }

    private var total: some View {
        Text(task.amount, format: .currency(code: "CNY"))
            .font(.title2.bold())
            .foregroundStyle(.primary)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("demo-total")
    }

    @ViewBuilder
    private func detail(_ title: String, value: String) -> some View {
        if typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 8) {
                Text(title).font(.caption).foregroundStyle(Color("SecondaryText"))
                Text(value)
            }
        } else {
            LabeledContent(title) { Text(value).foregroundStyle(Color("SecondaryText")) }
        }
    }

    private func confirm() {
        store.approve(id: task.id, approvalID: task.approvalID, revision: task.revision)
        if store.errorMessage == nil { dismiss() }
    }
}
