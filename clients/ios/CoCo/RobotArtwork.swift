import SwiftUI

struct RobotArtwork: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var listening = false

    var body: some View {
        Image("Robot")
            .resizable()
            .scaledToFit()
            .frame(maxWidth: 330)
            .scaleEffect(listening && !reduceMotion ? 1.035 : 1)
            .animation(reduceMotion ? nil : .smooth(duration: 0.3), value: listening)
            .accessibilityHidden(true)
    }
}
