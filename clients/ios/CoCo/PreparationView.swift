import SwiftUI

struct PreparationView: View {
    @Environment(TaskStore.self) private var store
    let task: TaskRecord

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            ActivityText(title: "Preparing pickup plan")
                .font(.callout)
                .padding(.vertical, 12)
                .accessibilityIdentifier("preparing-demo")
            Spacer(minLength: 0)
            Button {
                store.cancel(id: task.id)
            } label: {
                Label("Stop preparing demo", systemImage: "stop.circle")
                    .labelStyle(.iconOnly)
                    .font(.system(size: 22))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .foregroundStyle(Color("SecondaryText"))
            .accessibilityIdentifier("stop-preparing")
        }
    }
}
