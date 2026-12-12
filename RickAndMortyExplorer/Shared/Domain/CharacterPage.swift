import Foundation

/// Uma página de resultados da lista de personagens.
struct CharacterPage: Equatable, Sendable {
    let characters: [RMCharacter]
    let hasNextPage: Bool
    /// `true` quando a página veio do cache local por falta de conexão.
    let isFromCache: Bool

    init(characters: [RMCharacter], hasNextPage: Bool, isFromCache: Bool = false) {
        self.characters = characters
        self.hasNextPage = hasNextPage
        self.isFromCache = isFromCache
    }
}
