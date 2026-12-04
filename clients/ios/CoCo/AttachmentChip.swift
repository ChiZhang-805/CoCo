import SwiftUI
import QuickLook

struct AttachmentChip: View {
    @Environment(TaskStore.self) private var store
    @State private var extractionChatID: UUID?
    let file: ChatAttachment
    var remove: (() -> Void)?
    @State private var previewURL: URL?

    var body: some View {
        HStack(spacing: 4) {
            Button {
                previewURL = file.url
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: file.symbol).foregroundStyle(Color("AccentColor"))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(file.name).font(.subheadline).lineLimit(1)
                        Text(file.sizeLabel).font(.caption2).foregroundStyle(Color("SecondaryText"))
                    }
                }
                .padding(.leading, 12).padding(.vertical, 8)
                .frame(minHeight: 44).contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Preview \(file.name), \(file.sizeLabel)")
            if let remove {
                Button(action: remove) {
                    Label("Remove \(file.name)", systemImage: "xmark")
                        .labelStyle(.iconOnly).font(.caption).frame(width: 44, height: 44).contentShape(.rect)
                }
                .buttonStyle(.plain)
            } else { Spacer(minLength: 12) }
        }
        .background(Color("Background"), in: .rect(cornerRadius: 14))
        .quickLookPreview($previewURL)
        .contextMenu { Button("Extract text", systemImage: "text.viewfinder") { extractionChatID = store.selectedChatID } }
        .sheet(isPresented: Binding(get: { extractionChatID != nil }, set: { if !$0 { extractionChatID = nil } })) {
            if let chatID = extractionChatID { ExtractedTextView(file: file, chatID: chatID) }
        }
    }
}
