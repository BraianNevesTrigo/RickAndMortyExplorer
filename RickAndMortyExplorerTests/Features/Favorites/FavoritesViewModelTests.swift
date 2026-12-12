import XCTest
@testable import RickAndMortyExplorer

@MainActor
final class FavoritesViewModelTests: XCTestCase {
    private func makeSUT(repository: InMemoryFavoritesRepository) -> FavoritesViewModel {
        FavoritesViewModel(
            getFavorites: DefaultGetFavoritesUseCase(repository: repository),
            toggleFavorite: DefaultToggleFavoriteUseCase(repository: repository)
        )
    }

    func test_onAppear_withoutFavorites_showsEmptyState() async {
        let sut = makeSUT(repository: InMemoryFavoritesRepository())

        await sut.onAppear()

        XCTAssertEqual(sut.state, .empty)
    }

    func test_onAppear_withFavorites_showsThem() async {
        let sut = makeSUT(repository: InMemoryFavoritesRepository(favorites: [.fixture(id: 1), .fixture(id: 2)]))

        await sut.onAppear()

        XCTAssertEqual(sut.state, .loaded)
        XCTAssertEqual(sut.favorites.map(\.id), [1, 2])
    }

    func test_onAppear_onFailure_showsError() async {
        let repository = InMemoryFavoritesRepository()
        await repository.setError(DomainError.unknown)
        let sut = makeSUT(repository: repository)

        await sut.onAppear()

        XCTAssertEqual(sut.state, .error(ErrorMessage.text(for: DomainError.unknown)))
    }

    func test_remove_updatesList() async {
        let sut = makeSUT(repository: InMemoryFavoritesRepository(favorites: [.fixture(id: 1)]))
        await sut.onAppear()

        await sut.remove(.fixture(id: 1))

        XCTAssertEqual(sut.state, .empty)
        XCTAssertTrue(sut.favorites.isEmpty)
    }

    func test_didSelect_asksNavigatorToShowDetail() {
        let sut = makeSUT(repository: InMemoryFavoritesRepository())
        let navigator = NavigatorSpy()
        sut.navigator = navigator

        sut.didSelect(.fixture(id: 3))

        XCTAssertEqual(navigator.shownCharacters.map(\.id), [3])
    }
}
