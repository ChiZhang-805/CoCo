import Foundation
import Observation

@MainActor @Observable
final class TaskStore {
    private struct SavedState: Codable {
        var draft = ""
        var tasks: [TaskRecord] = []
    }

    var draft = ""
    private(set) var tasks: [TaskRecord] = []
    var errorMessage: String?
    private let fileURL: URL
    private var storageReadable = true

    init() {
        let directory = URL.applicationSupportDirectory.appending(path: "CoCo", directoryHint: .isDirectory)
        let testing = ProcessInfo.processInfo.arguments.contains("--ui-testing")
        fileURL = directory.appending(path: testing ? "ui-tests.json" : "tasks.json")
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            if testing && ProcessInfo.processInfo.arguments.contains("--reset") {
                if FileManager.default.fileExists(atPath: fileURL.path) {
                    try FileManager.default.removeItem(at: fileURL)
                }
            }
            if FileManager.default.fileExists(atPath: fileURL.path) {
                let saved = try JSONDecoder().decode(SavedState.self, from: Data(contentsOf: fileURL))
                draft = saved.draft
                tasks = saved.tasks
            }
            if testing && ProcessInfo.processInfo.arguments.contains("--sample") {
                useSample()
            }
        } catch {
            storageReadable = false
            errorMessage = "Saved tasks could not be opened. Your saved file has been retained."
        }
    }

    var activeTask: TaskRecord? {
        tasks.first { $0.status != .cancelled }
    }

    func saveDraft() {
        _ = persist(SavedState(draft: draft, tasks: tasks))
    }

    func useSample() {
        draft = TaskRecord.sampleInstruction
        saveDraft()
    }

    @discardableResult
    func submit() -> UUID? {
        guard !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        // One active demo prevents repeated taps from starting another pickup.
        if let activeTask { return activeTask.id }
        let record = TaskRecord(id: UUID(), instruction: draft, createdAt: .now,
                                status: .processing, revision: 1, approvalID: UUID())
        let updated = [record] + tasks
        guard persist(SavedState(draft: "", tasks: updated)) else { return nil }
        tasks = updated
        draft = ""
        return record.id
    }

    func refresh() {
        // The local demo becomes ready after a simulated service delay.
        // Foreground restoration uses the existing task identity, never submit().
        var updated = tasks
        for index in updated.indices where updated[index].status == .processing {
            if Date.now.timeIntervalSince(updated[index].createdAt) >= 1 {
                updated[index].status = .awaitingApproval
                updated[index].revision += 1
            }
        }
        guard updated != tasks, persist(SavedState(draft: draft, tasks: updated)) else { return }
        tasks = updated
    }

    func approve(id: UUID, approvalID: UUID, revision: Int) {
        guard let index = tasks.firstIndex(where: { $0.id == id }) else { return }
        guard tasks[index].status == .awaitingApproval,
              tasks[index].approvalID == approvalID, tasks[index].revision == revision else {
            errorMessage = "This task changed. Review its latest details."
            return
        }
        var updated = tasks
        updated[index].status = .awaitingMerchant
        updated[index].confirmedAt = .now
        updated[index].revision += 1
        guard persist(SavedState(draft: draft, tasks: updated)) else { return }
        tasks = updated
    }

    func cancel(id: UUID) {
        guard let index = tasks.firstIndex(where: { $0.id == id }), tasks[index].status != .cancelled else { return }
        var updated = tasks
        updated[index].status = .cancelled
        updated[index].revision += 1
        guard persist(SavedState(draft: draft, tasks: updated)) else { return }
        tasks = updated
    }

    private func persist(_ saved: SavedState) -> Bool {
        guard storageReadable else {
            errorMessage = "Saved tasks are unavailable. Reopen CoCo to try again."
            return false
        }
        do {
            try JSONEncoder().encode(saved).write(to: fileURL, options: [.atomic, .completeFileProtectionUnlessOpen])
            return true
        } catch {
            errorMessage = "Your changes could not be saved. Check available storage and try again."
            return false
        }
    }
}
