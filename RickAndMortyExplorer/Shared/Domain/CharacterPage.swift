import Foundation

/// Uma página de resultados da lista de personagens.
struct CharacterPage: Equatable, Sendable {
    let characters: [RMCharacter]
    let hasNextPage: Bool
}
