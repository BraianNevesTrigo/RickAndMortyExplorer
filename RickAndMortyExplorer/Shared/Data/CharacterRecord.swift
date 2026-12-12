import Foundation

/// Formato persistido de um personagem.
/// Separado da entidade para que mudanças no domínio não quebrem dados já salvos.
struct CharacterRecord: Codable, Equatable {
    let id: Int
    let name: String
    let status: String
    let species: String
    let type: String
    let gender: String
    let origin: String
    let location: String
    let imageURL: URL?
    let episodeCount: Int
}

extension CharacterRecord {
    init(_ character: RMCharacter) {
        self.init(
            id: character.id,
            name: character.name,
            status: CharacterMapper.apiValue(for: character.status),
            species: character.species,
            type: character.type,
            gender: CharacterMapper.apiValue(for: character.gender),
            origin: character.origin,
            location: character.location,
            imageURL: character.imageURL,
            episodeCount: character.episodeCount
        )
    }

    var domain: RMCharacter {
        RMCharacter(
            id: id,
            name: name,
            status: CharacterMapper.status(from: status),
            species: species,
            type: type,
            gender: CharacterMapper.gender(from: gender),
            origin: origin,
            location: location,
            imageURL: imageURL,
            episodeCount: episodeCount
        )
    }
}
