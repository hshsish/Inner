import Foundation
import SwiftData

@Model
final class FactorEntryEntity {
    @Attribute(.unique) var id: UUID
    var factorRawValue: String
    var occurredAt: Date
    var amount: Double?
    var unit: String?
    var note: String?
    var createdAt: Date

    init(id: UUID = UUID(), factorRawValue: String, occurredAt: Date, amount: Double? = nil, unit: String? = nil, note: String? = nil, createdAt: Date = .now) {
        self.id = id
        self.factorRawValue = factorRawValue
        self.occurredAt = occurredAt
        self.amount = amount
        self.unit = unit
        self.note = note
        self.createdAt = createdAt
    }
}
