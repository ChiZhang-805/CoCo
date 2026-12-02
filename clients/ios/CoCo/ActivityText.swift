// SwiftUI adaptation of OpenAI Apps SDK UI ShimmerText (MIT).
// See OpenAI-Apps-SDK-UI-LICENSE.txt for attribution and original source.
import SwiftUI

struct ActivityText: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @State private var startedAt = Date.now
    let title: String

    var body: some View {
        Text(title)
            .foregroundStyle(Color("SecondaryText"))
            .fixedSize(horizontal: false, vertical: true)
            .overlay {
                if !reduceMotion && phase == .active {
                    GeometryReader { geometry in
                        TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                            let elapsed = context.date.timeIntervalSince(startedAt)
                            let cycle = max(0, elapsed - 0.6).truncatingRemainder(dividingBy: 3)
                            let progress = min(cycle / 2.1, 1)
                            LinearGradient(colors: [.clear, .primary, .clear], startPoint: .leading, endPoint: .trailing)
                                .frame(width: geometry.size.width * 0.5)
                                .offset(x: geometry.size.width * (-0.5 + progress * 1.5))
                                .opacity(elapsed < 0.6 ? 0 : 1)
                        }
                    }
                    .mask(alignment: .leading) {
                        Text(title).fixedSize(horizontal: false, vertical: true)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .accessibilityHidden(true)
                    .allowsHitTesting(false)
                }
            }
    }
}
