import SwiftUI

struct LicensesView: View {
    private var notice: String {
        guard let url = Bundle.main.url(forResource: "OpenAI-Apps-SDK-UI-LICENSE", withExtension: "txt"),
              let text = try? String(contentsOf: url, encoding: .utf8) else {
            return "The license notice is unavailable. See Source & license in Settings."
        }
        return text
    }

    var body: some View {
        ScrollView {
            Text(verbatim: notice).font(.footnote).textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading).padding(20)
        }
        .navigationTitle("Open-source licenses")
        .navigationBarTitleDisplayMode(.inline)
    }
}
