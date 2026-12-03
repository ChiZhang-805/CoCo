@preconcurrency import AVFoundation
@preconcurrency import Speech
import Observation

@MainActor @Observable
final class SpeechInput {
    private(set) var isRecording = false
    private(set) var isRequesting = false
    private(set) var transcript = ""
    var issue: String?
    var permissionDenied = false
    private var engine: AVAudioEngine?
    private var recognition: SFSpeechRecognitionTask?
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var sessionID: UUID?
    private var audioSessionActive = false

    private var dictationLocale: Locale {
        let selection = UserDefaults.standard.string(forKey: "coco.dictationLanguage") ?? "System"
        return selection == "System" ? .current : Locale(identifier: selection)
    }

    func start() async {
        guard !isRecording, !isRequesting else { return }
        isRequesting = true
        issue = nil
        permissionDenied = false
        defer { isRequesting = false }
        let id = UUID()
        sessionID = id
        let microphone = await AVAudioApplication.requestRecordPermission()
        guard sessionID == id, !Task.isCancelled else { return }
        guard microphone else {
            permissionDenied = true
            issue = "Microphone access is off. Your draft is saved."
            return
        }
        let authorization = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in continuation.resume(returning: status) }
        }
        guard authorization == .authorized else {
            permissionDenied = true
            issue = "Speech recognition is off. You can keep typing."
            return
        }
        guard sessionID == id, !Task.isCancelled else { return }
        guard let recognizer = SFSpeechRecognizer(locale: dictationLocale), recognizer.isAvailable else {
            issue = "Speech recognition is unavailable. You can keep typing."
            return
        }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true)
            audioSessionActive = true
            let audioEngine = AVAudioEngine()
            let audioRequest = SFSpeechAudioBufferRecognitionRequest()
            audioRequest.shouldReportPartialResults = true
            let input = audioEngine.inputNode
            let format = input.outputFormat(forBus: 0)
            guard format.sampleRate > 0, format.channelCount > 0 else {
                throw CocoaError(.featureUnsupported)
            }
            engine = audioEngine
            request = audioRequest
            transcript = ""
            input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
                audioRequest.append(buffer)
            }
            recognition = recognizer.recognitionTask(with: audioRequest) { [weak self] result, error in
                let text = result?.bestTranscription.formattedString
                let finished = result?.isFinal ?? false
                let failed = error != nil
                Task { @MainActor in
                    guard let self, self.sessionID == id else { return }
                    if let text { self.transcript = text }
                    if finished || failed {
                        if failed && self.isRecording { self.issue = "Dictation stopped. Your text is saved." }
                        self.stop()
                    }
                }
            }
            audioEngine.prepare()
            try audioEngine.start()
            isRecording = true
        } catch {
            stop()
            issue = "Audio input is unavailable. You can keep typing."
        }
    }

    func stop() {
        sessionID = nil
        engine?.stop()
        engine?.inputNode.removeTap(onBus: 0)
        engine = nil
        request?.endAudio()
        recognition?.cancel()
        recognition = nil
        request = nil
        isRecording = false
        guard audioSessionActive else { return }
        audioSessionActive = false
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            issue = "Audio stopped. The system could not release the audio session."
        }
    }
}
