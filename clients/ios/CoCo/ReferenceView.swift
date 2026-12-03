import SwiftUI

struct ReferenceView: View {
    @Environment(TaskStore.self) private var store
    let reference: MessageReference
    var remove: (() -> Void)?
    private var sourceExists: Bool {
        store.conversations.contains { $0.id == reference.chatID && $0.messages.contains { $0.id == reference.messageID } }
    }
    var body: some View {
        HStack(spacing: 8) {
            Rectangle().fill(Color("AccentColor")).frame(width: 3)
            Button {
                if sourceExists { store.openMessage(chatID: reference.chatID, messageID: reference.messageID) }
            } label: {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Replying to \(reference.author)\(reference.isExcerpt ? " · Excerpt" : "")").font(.caption.weight(.semibold))
                    Text(reference.text).font(.footnote).lineLimit(2).foregroundStyle(.secondary)
                    if !sourceExists { Text("Original chat unavailable").font(.caption2).foregroundStyle(.secondary) }
                }.frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
            }.buttonStyle(.plain).disabled(!sourceExists).accessibilityIdentifier("quoted-reference")
            if let remove {
                Button("Remove quote", systemImage: "xmark", action: remove).labelStyle(.iconOnly).frame(width: 44, height: 44).accessibilityIdentifier("remove-quote")
            }
        }.fixedSize(horizontal: false, vertical: true).padding(8)
    }
}
