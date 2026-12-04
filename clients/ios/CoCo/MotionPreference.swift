import SwiftUI

extension EnvironmentValues {
    // Preserve the real system preference; the isolated UI-test launch can only reduce motion further.
    var cocoReduceMotion: Bool {
        accessibilityReduceMotion || (ProcessInfo.processInfo.arguments.contains("--ui-testing") &&
                                     ProcessInfo.processInfo.arguments.contains("--reduce-motion"))
    }
}
