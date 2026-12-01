import SwiftUI

struct TaskRow: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    let task: TaskRecord

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            Image(systemName: "cup.and.saucer.fill")
                .font(.title2)
                .foregroundStyle(Color("AccentColor"))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(task.title).font(.headline).foregroundStyle(.primary)
                Text(task.status.title).font(.subheadline).foregroundStyle(.secondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}
