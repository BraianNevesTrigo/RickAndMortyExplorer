import XCTest
@testable import RickAndMortyExplorer

@MainActor
final class CharacterDetailViewModelTests: XCTestCase {
    private func makeSUT(
        character: RMCharacter = .fixture(id: 1),
        repository: InMemoryFavoritesRepository = InMemoryFavoritesRepository()
    ) -> CharacterDetailViewModel {
        CharacterDetailViewModel(
            character: character,
            getFavoriteIDs: DefaultGetFavoriteIDsUseCase(repository: repository),
            toggleFavorite: DefaultToggleFavoriteUseCase(repository: repository)
        )
    }

    func test_onAppear_loadsFavoriteState() async {
        let repository = InMemoryFavoritesRepository(favorites: [.fixture(id: 1)])
        let sut = makeSUT(repository: repository)

        await sut.onAppear()

        XCTAssertTrue(sut.isFavorite)
    }

    func test_toggleFavorite_addsAndRemoves() async {
        let repository = InMemoryFavoritesRepository()
        let sut = makeSUT(repository: repository)

        await sut.toggleFavoriteTapped()
        XCTAssertTrue(sut.isFavorite)
        let favoritesAfterAdding = await repository.favorites
        XCTAssertEqual(favoritesAfterAdding.map(\.id), [1])

        await sut.toggleFavoriteTapped()
        XCTAssertFalse(sut.isFavorite)
        let favoritesAfterRemoving = await repository.favorites
        XCTAssertTrue(favoritesAfterRemoving.isEmpty)
    }

    func test_toggleFavorite_onFailure_showsErrorAndKeepsState() async {
        let repository = InMemoryFavoritesRepository()
        await repository.setError(DomainError.unknown)
        let sut = makeSUT(repository: repository)

        await sut.toggleFavoriteTapped()

        XCTAssertFalse(sut.isFavorite)
        XCTAssertTrue(sut.isShowingFavoriteError)
        XCTAssertFalse(sut.isUpdatingFavorite)
    }
}
