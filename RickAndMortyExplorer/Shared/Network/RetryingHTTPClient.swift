import Foundation

/// Quanto esperar entre novas tentativas.
struct RetryPolicy: Sendable {
    var maxRetries: Int = 3
    var baseDelay: TimeInterval = 1
    var maxDelay: TimeInterval = 10

    /// Usa o `Retry-After` do servidor quando existe; senão, backoff exponencial (1s, 2s, 4s…).
    func delay(forRetry retry: Int, retryAfter: TimeInterval?) -> TimeInterval {
        if let retryAfter {
            return min(max(retryAfter, 0), maxDelay)
        }
        return min(baseDelay * pow(2, Double(retry)), maxDelay)
    }
}

typealias Sleeper = @Sendable (TimeInterval) async throws -> Void

enum Sleepers {
    static let live: Sleeper = { seconds in
        try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
}

/// Decorator que tenta de novo quando a API responde 429 (rate limit).
///
/// Fica separado do `URLSessionHTTPClient` para que a política de retry possa ser
/// testada sem rede e trocada sem mexer no cliente. Só o 429 é repetido: outros erros
/// (sem conexão, 5xx, decodificação) sobem direto para a tela tratar.
struct RetryingHTTPClient: HTTPClient {
    private let wrapped: any HTTPClient
    private let policy: RetryPolicy
    private let sleep: Sleeper

    init(wrapping wrapped: any HTTPClient, policy: RetryPolicy = RetryPolicy(), sleep: @escaping Sleeper = Sleepers.live) {
        self.wrapped = wrapped
        self.policy = policy
        self.sleep = sleep
    }

    func get<Response: Decodable>(_ endpoint: Endpoint, as type: Response.Type) async throws -> Response {
        var retry = 0
        while true {
            do {
                return try await wrapped.get(endpoint, as: type)
            } catch APIError.rateLimited(let retryAfter) where retry < policy.maxRetries {
                try await sleep(policy.delay(forRetry: retry, retryAfter: retryAfter))
                retry += 1
            }
        }
    }
}
