import SwiftUI
import EventKit
import EventKitUI

/// The system editor owns calendar access. CoCo does not read the event store.
struct CalendarEventView: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    let item: FollowUp
    func makeCoordinator() -> Coordinator { Coordinator { dismiss() } }
    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let controller = EKEventEditViewController()
        controller.eventStore = context.coordinator.eventStore
        let event = EKEvent(eventStore: context.coordinator.eventStore)
        event.title = item.title
        event.startDate = item.dueDate ?? Date.now.addingTimeInterval(3600)
        event.endDate = event.startDate.addingTimeInterval(1800)
        event.notes = "Follow-up from CoCo."
        controller.event = event
        controller.editViewDelegate = context.coordinator
        return controller
    }
    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) { }
    @MainActor final class Coordinator: NSObject, EKEventEditViewDelegate {
        let eventStore = EKEventStore()
        let finish: () -> Void
        init(finish: @escaping () -> Void) { self.finish = finish }
        nonisolated func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            Task { @MainActor [weak self] in self?.finish() }
        }
    }
}
