import Foundation

/// Entidade de domínio que representa um personagem.
///
/// O prefixo `RM` evita conflito com `Swift.Character`.
/// Não conhece detalhes de API nem de persistência: essas camadas convertem
/// seus próprios modelos para esta entidade.
struct RMCharacter: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let status: CharacterStatus
    let species: String
    let type: String
    let gender: CharacterGender
    let origin: String
    let location: String
    let imageURL: URL?
    let episodeCount: Int
}
