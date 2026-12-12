import Foundation
@testable import RickAndMortyExplorer

extension RMCharacter {
    static func fixture(
        id: Int = 1,
        name: String = "Rick Sanchez",
        status: CharacterStatus = .alive,
        species: String = "Human",
        gender: CharacterGender = .male
    ) -> RMCharacter {
        RMCharacter(
            id: id,
            name: name,
            status: status,
            species: species,
            type: "",
            gender: gender,
            origin: "Earth (C-137)",
            location: "Citadel of Ricks",
            imageURL: URL(string: "https://rickandmortyapi.com/api/character/avatar/\(id).jpeg"),
            episodeCount: 51
        )
    }
}

extension CharacterPage {
    static func fixture(ids: ClosedRange<Int>, hasNextPage: Bool = false) -> CharacterPage {
        CharacterPage(
            characters: ids.map { RMCharacter.fixture(id: $0, name: "Character \($0)") },
            hasNextPage: hasNextPage
        )
    }
}
