import Foundation

protocol ProductAPIServicing {
    func fetchProduct(for code: String) async throws -> Product
}

final class ProductAPIService: ProductAPIServicing {

    private let baseURL: URL
    private let session: URLSession
    private let decoder: JSONDecoder

    init(baseURL: URL = URL(string: "https://world.openfoodfacts.org/api/v2")!,
         session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
        self.decoder = JSONDecoder()
    }

    func fetchProduct(for code: String) async throws -> Product {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw APIError.invalidCode }

        guard let encoded = trimmed.addingPercentEncoding(
                withAllowedCharacters: .urlPathAllowed) else {
            throw APIError.invalidURL
        }

        let url = baseURL
            .appendingPathComponent("product")
            .appendingPathComponent("\(encoded).json")

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("QRVerifier/1.0 (acviss-takehome)",
                         forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 15

        do {
            let (data, response) = try await session.data(for: request)

            guard let http = response as? HTTPURLResponse else {
                throw APIError.unknown(Strings.Errors.nonHTTPResponse)
            }

            switch http.statusCode {
            case 200:
                do {
                    let decoded = try decoder.decode(
                        OpenFoodFactsResponse.self, from: data)
                    return Product.from(response: decoded,
                                        fallbackCode: trimmed)
                } catch {
                    throw APIError.decodingFailed
                }
            case 404:
                throw APIError.notFound
            case 500...599:
                throw APIError.server(status: http.statusCode)
            default:
                throw APIError.unknown(
                    Strings.Errors.unexpectedStatus(http.statusCode))
            }
        } catch let error as APIError {
            throw error
        } catch let urlError as URLError where
                urlError.code == .notConnectedToInternet ||
                urlError.code == .networkConnectionLost ||
                urlError.code == .timedOut {
            throw APIError.offline
        } catch {
            throw APIError.unknown(error.localizedDescription)
        }
    }
}

final class MockProductAPIService: ProductAPIServicing {
    func fetchProduct(for code: String) async throws -> Product {
        try await Task.sleep(nanoseconds: 600_000_000)

        if code.lowercased().contains("fake") || code == "0000000000000" {
            return .mockUnverified
        }
        return .mockGenuine
    }
}
