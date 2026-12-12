import Foundation
@testable import RickAndMortyExplorer

final class CharacterRepositoryMock: CharacterRepository, @unchecked Sendable {
    var result: Result<CharacterPage, Error> = .success(CharacterPage(characters: [], hasNextPage: false))
    private(set) var receivedQueries: [CharacterQuery] = []

    func fetchCharacters(query: CharacterQuery) async throws -> CharacterPage {
        receivedQueries.append(query)
        return try result.get()
    }
}
