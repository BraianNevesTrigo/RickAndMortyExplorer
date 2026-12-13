import Foundation

protocol FetchCharactersUseCase: Sendable {
    func execute(_ query: CharacterQuery) async throws -> CharacterPage
}

/// Normaliza os parâmetros de busca antes de consultar o repositório.
struct DefaultFetchCharactersUseCase: FetchCharactersUseCase {
    private let repository: CharacterRepository

    init(repository: CharacterRepository) {
        self.repository = repository
    }

    func execute(_ query: CharacterQuery) async throws -> CharacterPage {
        var sanitized = query
        sanitized.name = query.name.trimmingCharacters(in: .whitespacesAndNewlines)
        sanitized.page = max(1, query.page)
        return try await repository.fetchCharacters(query: sanitized)
    }
}
