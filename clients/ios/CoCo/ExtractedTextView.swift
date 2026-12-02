import SwiftUI

struct ExtractedTextView: View {
    @Environment(TaskStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let file: ChatAttachment
    let chatID: UUID
    @State private var result: AttachmentTextExtractor.Result?
    @State private var issue: String?
    var body: some View {
        NavigationStack {
            Group {
                if let result {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(result.note).font(.footnote).foregroundStyle(.secondary)
                            Text(result.text).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading)
                        }.padding()
                    }
                } else if let issue { ContentUnavailableView("Couldn’t extract text", systemImage: "doc.text", description: Text(issue)) }
                else { ProgressView("Reading on this iPhone…") }
            }
            .navigationTitle("Extract text").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Done") { dismiss() } }
                if let result {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Insert") { store.insertText("Text from \(file.name):\n\(result.text)", into: chatID); dismiss() }
                            .accessibilityIdentifier("insert-extracted-text")
                    }
                }
            }
            .task {
                do { let extracted = try await AttachmentTextExtractor.shared.extract(file); try Task.checkCancellation(); result = extracted }
                catch is CancellationError { }
                catch { issue = error.localizedDescription }
            }
        }
    }
}
