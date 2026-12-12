import Foundation

/// Fonte de personagens da lista.
protocol CharacterRepository: Sendable {
    /// Retorna uma página de personagens.
    /// Uma busca sem resultados retorna uma página vazia, e não um erro.
    func fetchCharacters(query: CharacterQuery) async throws -> CharacterPage
}
