import Foundation

/// Converte entre os valores textuais da API e as entidades de domínio.
enum CharacterMapper {
    static func map(_ dto: CharacterDTO) -> RMCharacter {
        RMCharacter(
            id: dto.id,
            name: dto.name,
            status: status(from: dto.status),
            species: dto.species,
            type: dto.type,
            gender: gender(from: dto.gender),
            origin: dto.origin.name,
            location: dto.location.name,
            imageURL: URL(string: dto.image),
            episodeCount: dto.episode.count
        )
    }

    static func map(_ dto: CharacterPageDTO) -> CharacterPage {
        CharacterPage(
            characters: dto.results.map { CharacterMapper.map($0) },
            hasNextPage: dto.info.next != nil
        )
    }

    static func status(from rawValue: String) -> CharacterStatus {
        switch rawValue.lowercased() {
        case "alive": return .alive
        case "dead": return .dead
        default: return .unknown
        }
    }

    static func apiValue(for status: CharacterStatus) -> String {
        switch status {
        case .alive: return "alive"
        case .dead: return "dead"
        case .unknown: return "unknown"
        }
    }

    static func gender(from rawValue: String) -> CharacterGender {
        switch rawValue.lowercased() {
        case "female": return .female
        case "male": return .male
        case "genderless": return .genderless
        default: return .unknown
        }
    }

    static func apiValue(for gender: CharacterGender) -> String {
        switch gender {
        case .female: return "female"
        case .male: return "male"
        case .genderless: return "genderless"
        case .unknown: return "unknown"
        }
    }
}
