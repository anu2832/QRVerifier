import Foundation
import Combine

@MainActor
final class ScannerViewModel: ObservableObject {

    enum State: Equatable {
        case idle
        case loading(code: String)
        case success(Product)
        case failure(message: String, code: String)
    }

    @Published private(set) var state: State = .idle

    private let api: ProductAPIServicing
    private let repository: ScanHistoryRepositing

    private var lastHandledCode: String?
    private var lastHandledAt: Date = .distantPast
    private let debounceInterval: TimeInterval = 2.0

    init(api: ProductAPIServicing,
         repository: ScanHistoryRepositing) {
        self.api = api
        self.repository = repository
    }

    func handleScannedCode(_ code: String) {
        let now = Date()
        if code == lastHandledCode,
           now.timeIntervalSince(lastHandledAt) < debounceInterval {
            return
        }
        lastHandledCode = code
        lastHandledAt = now

        Task { await verify(code: code) }
    }

    func reset() {
        state = .idle
        lastHandledCode = nil
    }

    private func verify(code: String) async {
        state = .loading(code: code)
        do {
            let product = try await api.fetchProduct(for: code)
            try? repository.save(code: code,
                                 product: product,
                                 status: product.status)
            state = .success(product)
        } catch let error as APIError {
            if error != .offline {
                try? repository.save(code: code,
                                     product: nil,
                                     status: .unverified)
            }
            state = .failure(
                message: error.errorDescription ?? Strings.Common.unknownError,
                code: code)
        } catch {
            state = .failure(message: error.localizedDescription, code: code)
        }
    }
}
