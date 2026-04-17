import CoreData
import Foundation

protocol ScanHistoryRepositing {
    func save(code: String, product: Product?, status: VerificationStatus) throws
    func fetchAll(matching query: String,
                  statusFilter: VerificationStatus?) throws -> [ScanEntry]
    func delete(_ entry: ScanEntry) throws
    func clearAll() throws
}

final class ScanHistoryRepository: ScanHistoryRepositing {

    private let context: NSManagedObjectContext

    init(context: NSManagedObjectContext) {
        self.context = context
    }

    func save(code: String,
              product: Product?,
              status: VerificationStatus) throws {
        let entry = ScanEntry(context: context)
        entry.id = UUID()
        entry.code = code
        entry.productName = product?.name
        entry.brand = product?.brand
        entry.category = product?.category
        entry.imageURLString = product?.imageURL?.absoluteString
        entry.isVerified = (status == .genuine)
        entry.scannedAt = Date()
        try context.save()
    }

    func fetchAll(matching query: String = "",
                  statusFilter: VerificationStatus? = nil) throws -> [ScanEntry] {
        let request: NSFetchRequest<ScanEntry> = ScanEntry.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(keyPath: \ScanEntry.scannedAt, ascending: false)
        ]

        var predicates: [NSPredicate] = []

        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            predicates.append(NSPredicate(
                format: "code CONTAINS[cd] %@ OR productName CONTAINS[cd] %@ OR brand CONTAINS[cd] %@",
                trimmed, trimmed, trimmed))
        }

        if let statusFilter {
            predicates.append(NSPredicate(
                format: "isVerified == %@",
                NSNumber(value: statusFilter == .genuine)))
        }

        if !predicates.isEmpty {
            request.predicate = NSCompoundPredicate(
                andPredicateWithSubpredicates: predicates)
        }
        return try context.fetch(request)
    }

    func delete(_ entry: ScanEntry) throws {
        context.delete(entry)
        try context.save()
    }

    func clearAll() throws {
        let request: NSFetchRequest<NSFetchRequestResult> =
            ScanEntry.fetchRequest()
        let deleteRequest = NSBatchDeleteRequest(fetchRequest: request)
        try context.execute(deleteRequest)
        try context.save()
    }
}

extension ScanEntry {
    var verificationStatus: VerificationStatus {
        isVerified ? .genuine : .unverified
    }
}
