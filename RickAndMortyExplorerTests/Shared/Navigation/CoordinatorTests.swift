import XCTest
@testable import RickAndMortyExplorer

@MainActor
final class CoordinatorTests: XCTestCase {
    private func makeDependencies() -> AppDependencies {
        AppDependencies(
            characterRepository: CharacterRepositoryMock(),
            favoritesRepository: InMemoryFavoritesRepository()
        )
    }

    func test_charactersCoordinator_selectingCharacterPushesDetail() {
        let sut = CharactersCoordinator(dependencies: makeDependencies())
        let character = RMCharacter.fixture(id: 9)

        sut.listViewModel.didSelect(character)

        XCTAssertEqual(sut.path, [.characterDetail(character)])
    }

    func test_favoritesCoordinator_selectingCharacterPushesDetail() {
        let sut = FavoritesCoordinator(dependencies: makeDependencies())
        let character = RMCharacter.fixture(id: 4)

        sut.favoritesViewModel.didSelect(character)

        XCTAssertEqual(sut.path, [.characterDetail(character)])
    }

    func test_popToRoot_clearsPath() {
        let sut = CharactersCoordinator(dependencies: makeDependencies())
        sut.push(.characterDetail(.fixture(id: 1)))
        sut.push(.characterDetail(.fixture(id: 2)))

        sut.popToRoot()

        XCTAssertTrue(sut.path.isEmpty)
    }
}
