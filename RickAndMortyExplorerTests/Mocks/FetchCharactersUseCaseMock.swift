import Foundation
@testable import RickAndMortyExplorer

/// Responde com os resultados enfileirados, na ordem, e registra as consultas recebidas.
final class FetchCharactersUseCaseMock: FetchCharactersUseCase, @unchecked Sendable {
    var results: [Result<CharacterPage, Error>] = []
    private(set) var receivedQueries: [CharacterQuery] = []

    func execute(_ query: CharacterQuery) async throws -> CharacterPage {
        receivedQueries.append(query)
        guard !results.isEmpty else {
            return CharacterPage(characters: [], hasNextPage: false)
        }
        return try results.removeFirst().get()
    }
}
