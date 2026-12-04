// SwiftUI adaptation of OpenAI Apps SDK UI ShimmerText (MIT).
// See OpenAI-Apps-SDK-UI-LICENSE.txt for attribution and original source.
import SwiftUI

struct ActivityText: View {
    @Environment(\.cocoReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    let title: String

    var body: some View {
        Text(title)
            .foregroundStyle(Color("SecondaryText"))
            .fixedSize(horizontal: false, vertical: true)
            .overlay {
                if !reduceMotion && phase == .active {
                    GeometryReader { geometry in
                        PhaseAnimator([false, true]) { atEnd in
                            LinearGradient(colors: [.clear, .primary, .clear], startPoint: .leading, endPoint: .trailing)
                                .frame(width: geometry.size.width * 0.5)
                                .offset(x: geometry.size.width * (atEnd ? 1 : -0.5))
                        } animation: { atEnd in
                            atEnd ? .linear(duration: 2.1).delay(0.9) : .linear(duration: 0)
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
