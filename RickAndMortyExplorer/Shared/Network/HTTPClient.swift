import Foundation

protocol HTTPClient: Sendable {
    func get<Response: Decodable>(_ endpoint: Endpoint, as type: Response.Type) async throws -> Response
}

/// Cliente HTTP baseado em `URLSession` com async/await.
///
/// Não guarda estado mutável, então é `Sendable` e pode ser chamado de qualquer contexto.
/// Como `URLSession.data(for:)` já executa fora da main thread, não há troca manual de filas.
struct URLSessionHTTPClient: HTTPClient {
    private let baseURL: URL
    private let session: URLSession

    init(baseURL: URL = APIConfiguration.baseURL, session: URLSession = URLSessionHTTPClient.makeDefaultSession()) {
        self.baseURL = baseURL
        self.session = session
    }

    /// Timeout de 15s (o padrão é 60s). Numa rede ruim, o usuário não fica um minuto esperando:
    /// o timeout vira `.noConnection` e a lista cai no cache offline.
    static func makeDefaultSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 15
        return URLSession(configuration: configuration)
    }

    func get<Response: Decodable>(_ endpoint: Endpoint, as type: Response.Type) async throws -> Response {
        let request = try endpoint.makeRequest(baseURL: baseURL)
        let (data, response) = try await perform(request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        if httpResponse.statusCode == 429 {
            throw APIError.rateLimited(retryAfter: Self.retryAfter(from: httpResponse))
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            throw APIError.httpStatus(httpResponse.statusCode)
        }

        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw APIError.decoding
        }
    }

    /// Lê o `Retry-After` em segundos. O formato de data HTTP é ignorado e cai no backoff padrão.
    static func retryAfter(from response: HTTPURLResponse) -> TimeInterval? {
        response.value(forHTTPHeaderField: "Retry-After").flatMap { TimeInterval($0) }
    }

    private func perform(_ request: URLRequest) async throws -> (Data, URLResponse) {
        do {
            return try await session.data(for: request)
        } catch let error as CancellationError {
            throw error
        } catch let error as URLError where error.code == .cancelled {
            // Cancelamento não é falha: quem chamou desistiu da requisição (ex.: nova busca).
            throw CancellationError()
        } catch let error as URLError {
            throw APIError(urlError: error)
        } catch {
            throw APIError.transport
        }
    }
}
