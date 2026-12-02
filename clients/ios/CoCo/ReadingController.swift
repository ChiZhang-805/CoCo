import AVFoundation
import Observation

@MainActor @Observable
final class ReadingController: NSObject, AVSpeechSynthesizerDelegate {
    override init() { super.init(); synthesizer.delegate = self }
    private let synthesizer = AVSpeechSynthesizer()
    private(set) var messageID: UUID?

    func read(_ message: ChatMessage) {
        stop()
        messageID = message.id
        let utterance = AVSpeechUtterance(string: message.text)
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        synthesizer.speak(utterance)
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor [weak self] in
            guard let self, !self.synthesizer.isSpeaking else { return }
            self.messageID = nil
        }
    }

    func stop() {
        synthesizer.stopSpeaking(at: .immediate)
        messageID = nil
    }
}
