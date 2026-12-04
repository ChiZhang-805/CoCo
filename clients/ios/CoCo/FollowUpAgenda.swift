import Foundation

struct FollowUpAgenda {
    enum Scope: String, CaseIterable { case all = "All", today = "Today", open = "Open", completed = "Completed" }
    struct Group: Identifiable {
        let title: String
        let items: [FollowUp]
        var id: String { title }
    }
    static func groups(_ items: [FollowUp], scope: Scope, now: Date, calendar: Calendar = .current) -> [Group] {
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        let selected = items.filter {
            switch scope {
            case .all: true
            case .open: $0.completedAt == nil
            case .completed: $0.completedAt != nil
            case .today: $0.completedAt == nil && ($0.dueDate.map { $0 < tomorrow } ?? false)
            }
        }.sorted {
            if ($0.completedAt == nil) != ($1.completedAt == nil) { return $0.completedAt == nil }
            if let left = $0.completedAt, let right = $1.completedAt, left != right { return left > right }
            if $0.dueDate != $1.dueDate { return ($0.dueDate ?? .distantFuture) < ($1.dueDate ?? .distantFuture) }
            if $0.createdAt != $1.createdAt { return $0.createdAt < $1.createdAt }
            return $0.id.uuidString < $1.id.uuidString
        }
        func group(_ item: FollowUp) -> String {
            if item.completedAt != nil { return "Completed" }
            guard let date = item.dueDate else { return "Anytime" }
            if date < now { return "Overdue" }
            return date < tomorrow ? "Today" : "Upcoming"
        }
        return ["Overdue", "Today", "Upcoming", "Anytime", "Completed"].compactMap { title in
            let matches = selected.filter { group($0) == title }
            return matches.isEmpty ? nil : Group(title: title, items: matches)
        }
    }
}
