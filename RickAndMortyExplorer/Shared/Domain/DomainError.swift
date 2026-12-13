import Foundation

/// Erros que a camada de apresentação sabe tratar.
/// A camada de dados traduz erros técnicos (HTTP, URLError, decodificação) para estes casos.
enum DomainError: Error, Equatable, Sendable {
    case noConnection
    case notFound
    case server
    case rateLimited
    case invalidData
    case unknown
}
