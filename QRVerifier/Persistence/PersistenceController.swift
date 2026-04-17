import CoreData

struct PersistenceController {

    static let shared = PersistenceController()

    static let preview: PersistenceController = {
        let controller = PersistenceController(inMemory: true)
        let ctx = controller.container.viewContext

        let samples: [(code: String, name: String, brand: String?, verified: Bool)] = [
            ("3017624010701", "Nutella",          "Ferrero",       true),
            ("5449000000996", "Coca-Cola",        "Coca-Cola",     true),
            ("0000000000000", "Unknown product",  nil,             false),
            ("8001505005707", "San Pellegrino",   "Nestlé Waters", true),
            ("FAKE-9999",     "Unknown product",  nil,             false),
        ]
        for (i, s) in samples.enumerated() {
            let entry = ScanEntry(context: ctx)
            entry.id = UUID()
            entry.code = s.code
            entry.productName = s.name
            entry.brand = s.brand
            entry.isVerified = s.verified
            entry.scannedAt = Date().addingTimeInterval(TimeInterval(-i * 3600))
        }
        try? ctx.save()
        return controller
    }()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "QRVerifier")

        if inMemory {
            container.persistentStoreDescriptions.first?.url =
                URL(fileURLWithPath: "/dev/null")
        }

        container.loadPersistentStores { _, error in
            if let error = error as NSError? {
                assertionFailure("Unresolved Core Data error: \(error)")
            }
        }

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy =
            NSMergeByPropertyObjectTrumpMergePolicy
    }
}
