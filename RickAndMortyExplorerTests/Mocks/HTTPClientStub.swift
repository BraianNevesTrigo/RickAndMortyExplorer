import Foundation
@testable import RickAndMortyExplorer

/// Devolve um JSON fixo (decodificado de verdade) ou um erro, e registra os endpoints chamados.
final class HTTPClientStub: HTTPClient, @unchecked Sendable {
    var result: Result<Data, Error>
    private(set) var receivedEndpoints: [Endpoint] = []

    init(result: Result<Data, Error>) {
        self.result = result
    }

    func get<Response: Decodable>(_ endpoint: Endpoint, as type: Response.Type) async throws -> Response {
        receivedEndpoints.append(endpoint)
        let data = try result.get()
        return try JSONDecoder().decode(Response.self, from: data)
    }
}
