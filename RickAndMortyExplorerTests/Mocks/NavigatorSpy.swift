import Foundation
@testable import RickAndMortyExplorer

@MainActor
final class NavigatorSpy: CharacterListNavigating, FavoritesNavigating {
    private(set) var shownCharacters: [RMCharacter] = []

    func showDetail(for character: RMCharacter) {
        shownCharacters.append(character)
    }
}
