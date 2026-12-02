// SwiftUI adaptation of OpenAI Apps SDK UI LoadingDots (MIT).
// See OpenAI-Apps-SDK-UI-LICENSE.txt for attribution and original source.
import SwiftUI

struct ActivityDots: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    @ScaledMetric(relativeTo: .caption) private var diameter = 4.0
    @State private var startedAt = Date.now

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion || phase != .active)) { context in
            HStack(spacing: 3) {
                ForEach(0..<3) { index in
                    Circle().fill(Color("SecondaryText"))
                        .frame(width: diameter, height: diameter)
                        .opacity(reduceMotion || phase != .active ? 1 : opacity(index: index, at: context.date))
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func opacity(index: Int, at date: Date) -> Double {
        let elapsed = max(0, date.timeIntervalSince(startedAt) - Double(index) * 0.2)
        let cycle = elapsed.truncatingRemainder(dividingBy: 1)
        let pulse = cycle < 0.2 ? cycle / 0.2 : (1 - cycle) / 0.8
        return 0.45 + 0.55 * (0.5 - 0.5 * cos(.pi * pulse))
    }
}
