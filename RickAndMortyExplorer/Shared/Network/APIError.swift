import Foundation

/// Erros técnicos da camada de rede. Não saem da camada de dados:
/// os repositórios convertem para `DomainError`.
enum APIError: Error, Equatable, Sendable {
    case invalidURL
    case noConnection
    case invalidResponse
    case httpStatus(Int)
    /// 429 Too Many Requests. `retryAfter` vem do header `Retry-After`, quando presente.
    case rateLimited(retryAfter: TimeInterval?)
    case decoding
    case transport
}

extension APIError {
    init(urlError: URLError) {
        switch urlError.code {
        case .notConnectedToInternet,
             .networkConnectionLost,
             .cannotFindHost,
             .cannotConnectToHost,
             .timedOut,
             .dataNotAllowed,
             .internationalRoamingOff:
            self = .noConnection
        default:
            self = .transport
        }
    }

    var domainError: DomainError {
        switch self {
        case .noConnection:
            return .noConnection
        case .rateLimited:
            return .rateLimited
        case .httpStatus(404):
            return .notFound
        case .httpStatus(let code) where code >= 500:
            return .server
        case .decoding, .invalidResponse:
            return .invalidData
        case .invalidURL, .httpStatus, .transport:
            return .unknown
        }
    }
}
