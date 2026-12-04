import SwiftUI

struct MarkdownMessageView: View {
    let text: String
    @ScaledMetric(relativeTo: .body) private var size = 16.0

    var body: some View {
        let pieces = text.components(separatedBy: "```")
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(pieces.enumerated()), id: \.offset) { index, piece in
                if index.isMultiple(of: 2) {
                    Text(LocalizedStringKey(piece)).font(.system(size: size))
                        .textSelection(.enabled).fixedSize(horizontal: false, vertical: true)
                } else {
                    let code = piece.split(separator: "\n", maxSplits: 1, omittingEmptySubsequences: false)
                    let language = String(code.first ?? "")
                    let content = code.count > 1 ? String(code[1]) : piece
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(language.isEmpty ? "Code" : language).font(.caption).foregroundStyle(.secondary)
                            Spacer()
                            Button("Copy code", systemImage: "doc.on.doc") { UIPasteboard.general.string = content }
                                .labelStyle(.iconOnly).frame(width: 44, height: 44)
                        }
                        ScrollView(.horizontal) {
                            Text(content).font(.system(.callout, design: .monospaced)).textSelection(.enabled)
                        }
                    }.padding(12).background(Color("Surface"), in: .rect(cornerRadius: 14))
                }
            }
        }
    }
}
