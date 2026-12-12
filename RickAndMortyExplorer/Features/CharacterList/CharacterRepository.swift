import Foundation

/// Fonte de personagens da lista.
protocol CharacterRepository: Sendable {
    /// Retorna uma página de personagens.
    /// Uma busca sem resultados retorna uma página vazia, e não um erro.
    func fetchCharacters(query: CharacterQuery) async throws -> CharacterPage
}

struct DefaultCharacterRepository: CharacterRepository {
    private let client: any HTTPClient

    init(client: any HTTPClient) {
        self.client = client
    }

    func fetchCharacters(query: CharacterQuery) async throws -> CharacterPage {
        do {
            let dto = try await client.get(CharacterEndpoints.list(query), as: CharacterPageDTO.self)
            return CharacterMapper.map(dto)
        } catch APIError.httpStatus(let code) where code == 404 {
            // A API responde 404 quando a busca não encontra nada.
            // Para o app isso é uma lista vazia, não um erro.
            return CharacterPage(characters: [], hasNextPage: false)
        } catch let error as APIError {
            throw error.domainError
        }
    }
}
