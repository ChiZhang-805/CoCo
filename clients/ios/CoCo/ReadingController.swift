@preconcurrency import AVFoundation
import Observation

@MainActor @Observable
final class ReadingController: NSObject, AVSpeechSynthesizerDelegate {
    private var synthesizer: AVSpeechSynthesizer?
    private var utteranceID: ObjectIdentifier?
    private var audioSessionActive = false
    var issue: String?
    private(set) var messageID: UUID?
    private(set) var isPaused = false

    func read(_ message: ChatMessage) {
        stop()
        issue = nil
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: .duckOthers)
            try session.setActive(true)
            audioSessionActive = true
        } catch { issue = "Audio playback is unavailable. Try reading this message again."; return }
        if synthesizer == nil { synthesizer = AVSpeechSynthesizer(); synthesizer?.delegate = self }
        messageID = message.id
        let utterance = AVSpeechUtterance(string: message.text)
        let speed = UserDefaults.standard.string(forKey: "coco.readingSpeed") ?? "Natural"
        utterance.rate = speed == "Slower" ? 0.4 : speed == "Faster" ? 0.6 : AVSpeechUtteranceDefaultSpeechRate
        utteranceID = ObjectIdentifier(utterance)
        synthesizer?.speak(utterance)
    }

    func togglePause() {
        guard let synthesizer else { return }
        if isPaused { if synthesizer.continueSpeaking() { isPaused = false } }
        else if synthesizer.pauseSpeaking(at: .immediate) { isPaused = true }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { finish(utterance) }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { finish(utterance) }
    private nonisolated func finish(_ utterance: AVSpeechUtterance) {
        let id = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in
            guard let self, self.utteranceID == id else { return }
            self.messageID = nil; self.utteranceID = nil; self.isPaused = false
            self.releaseAudio()
        }
    }
    func stop() {
        utteranceID = nil; messageID = nil; isPaused = false
        synthesizer?.stopSpeaking(at: .immediate)
        releaseAudio()
    }
    private func releaseAudio() {
        guard audioSessionActive else { return }
        audioSessionActive = false
        do { try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        catch { issue = "Reading stopped. The system could not release the audio session." }
    }
}
