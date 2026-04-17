import Foundation

enum APIError: LocalizedError, Equatable {
    case invalidURL
    case invalidCode
    case notFound
    case decodingFailed
    case offline
    case server(status: Int)
    case unknown(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:       return Strings.Errors.invalidURL
        case .invalidCode:      return Strings.Errors.invalidCode
        case .notFound:         return Strings.Errors.notFound
        case .decodingFailed:   return Strings.Errors.decodingFailed
        case .offline:          return Strings.Errors.offline
        case .server(let s):    return Strings.Errors.server(status: s)
        case .unknown(let msg): return msg
        }
    }
}
