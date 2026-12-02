// SwiftUI adaptation of OpenAI Apps SDK UI LoadingDots (MIT).
// See OpenAI-Apps-SDK-UI-LICENSE.txt for attribution and original source.
import SwiftUI

struct ActivityDots: View {
    @Environment(\.cocoReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @ScaledMetric(relativeTo: .caption) private var diameter = 4.0

    var body: some View {
        Group {
            if reduceMotion || phase != .active { dots(highlighted: nil) }
            else {
                PhaseAnimator([0, 1, 2]) { index in
                    dots(highlighted: index)
                } animation: { _ in .easeInOut(duration: 1.0 / 3) }
            }
        }
        .accessibilityHidden(true)
    }

    private func dots(highlighted: Int?) -> some View {
        HStack(spacing: 3) {
            ForEach(0..<3) { index in
                Circle().fill(Color("SecondaryText"))
                    .frame(width: diameter, height: diameter)
                    .opacity(highlighted == nil || index == highlighted ? 1 : 0.45)
            }
        }
    }
}
