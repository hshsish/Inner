import Foundation
import SwiftData

@MainActor
final class FactorEntryRepository {
    private let context: ModelContext
    init(context: ModelContext) { self.context = context }

    func add(factor: CheckInTag, at date: Date, amount: Double? = nil, unit: String? = nil, note: String? = nil) throws {
        context.insert(FactorEntryEntity(factorRawValue: factor.rawValue, occurredAt: date, amount: amount, unit: unit, note: note))
        try context.save()
    }

    func fetch(from start: Date, through end: Date) throws -> [FactorEntry] {
        let descriptor = FetchDescriptor<FactorEntryEntity>(predicate: #Predicate { $0.occurredAt >= start && $0.occurredAt <= end }, sortBy: [SortDescriptor(\.occurredAt, order: .reverse)])
        return try context.fetch(descriptor).compactMap { entity in
            guard let factor = CheckInTag(rawValue: entity.factorRawValue) else { return nil }
            return FactorEntry(id: entity.id, factor: factor, occurredAt: entity.occurredAt, amount: entity.amount, unit: entity.unit, note: entity.note, createdAt: entity.createdAt)
        }
    }

    func delete(id: UUID) throws {
        let descriptor = FetchDescriptor<FactorEntryEntity>(predicate: #Predicate { $0.id == id })
        if let item = try context.fetch(descriptor).first { context.delete(item); try context.save() }
    }
}
