import Foundation
@testable import RickAndMortyExplorer

/// Responde com os resultados enfileirados, um por chamada.
final class SequencedHTTPClientStub: HTTPClient, @unchecked Sendable {
    private var results: [Result<Data, Error>]
    private(set) var callCount = 0

    init(results: [Result<Data, Error>]) {
        self.results = results
    }

    func get<Response: Decodable>(_ endpoint: Endpoint, as type: Response.Type) async throws -> Response {
        callCount += 1
        let data = try results.removeFirst().get()
        return try JSONDecoder().decode(Response.self, from: data)
    }
}

/// Registra os tempos de espera sem dormir de verdade.
final class SleepRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var recorded: [TimeInterval] = []

    var delays: [TimeInterval] {
        lock.lock(); defer { lock.unlock() }
        return recorded
    }

    var sleeper: Sleeper {
        { [self] seconds in
            lock.lock(); recorded.append(seconds); lock.unlock()
        }
    }
}
