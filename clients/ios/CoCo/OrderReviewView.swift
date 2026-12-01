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
                        .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    Text("1 drink · Regular").foregroundStyle(Color("SecondaryText"))
                    Divider()
                    LabeledContent("Pick up", value: task.pickup)
                    LabeledContent("Meet me", value: task.destination)
                    Divider()
                    LabeledContent("Demo total") {
                        Text(task.amount, format: .currency(code: "CNY"))
                            .font(.title2.bold())
                    }
                    Text("Simulated order. Payment takes place in the merchant’s app.")
                        .font(.footnote)
                        .foregroundStyle(Color("SecondaryText"))
                    Button("Confirm demo order", action: confirm)
                        .font(.headline)
                        .buttonStyle(.glassProminent)
                        .tint(Color("PrimaryFill"))
                        .foregroundStyle(Color("PrimaryText"))
                        .controlSize(.extraLarge)
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("confirm-order")
                }
                .padding(24)
            }
            .background(Color("Background"))
            .navigationTitle("Review order")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", role: .cancel) { dismiss() } }
                ToolbarItem(placement: .topBarTrailing) { DemoLabel() }
            }
        }
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func confirm() {
        store.approve(id: task.id, approvalID: task.approvalID, revision: task.revision)
        if store.errorMessage == nil { dismiss() }
    }
}
