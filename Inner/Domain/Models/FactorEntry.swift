import Foundation

struct FactorEntry: Identifiable, Sendable, Equatable {
    let id: UUID
    let factor: CheckInTag
    let occurredAt: Date
    let amount: Double?
    let unit: String?
    let note: String?
    let createdAt: Date
}
