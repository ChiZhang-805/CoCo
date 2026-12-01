import Foundation

struct TaskRecord: Codable, Identifiable, Equatable {
    enum Status: String, Codable {
        case processing, awaitingApproval, awaitingMerchant, cancelled

        var title: String {
            switch self {
            case .processing: "Preparing your demo"
            case .awaitingApproval: "Ready to review"
            case .awaitingMerchant: "Awaiting merchant"
            case .cancelled: "Cancelled"
            }
        }

        var symbol: String {
            switch self {
            case .processing: "ellipsis"
            case .awaitingApproval: "hand.raised.fill"
            case .awaitingMerchant: "clock"
            case .cancelled: "xmark"
            }
        }
    }

    let id: UUID
    let instruction: String
    let createdAt: Date
    var status: Status
    var revision: Int
    var approvalID: UUID
    var confirmedAt: Date?

    static let sampleInstruction = "Pick up my milk tea at the Student Center and meet me at the library entrance."
    var title: String { "Milk tea pickup" }
    var pickup: String { "Student Center" }
    var destination: String { "Library entrance" }
    var demo: Bool { true }
    var amount: Decimal { 18 }
}
