import XCTest
@testable import RickAndMortyExplorer

final class FavoritesUseCasesTests: XCTestCase {
    func test_toggle_addsCharacterWhenNotFavorite() async throws {
        let repository = InMemoryFavoritesRepository()
        let sut = DefaultToggleFavoriteUseCase(repository: repository)

        let isFavorite = try await sut.execute(.fixture(id: 1))

        XCTAssertTrue(isFavorite)
        let favorites = await repository.favorites
        XCTAssertEqual(favorites.map(\.id), [1])
    }

    func test_toggle_removesCharacterWhenAlreadyFavorite() async throws {
        let repository = InMemoryFavoritesRepository(favorites: [.fixture(id: 1)])
        let sut = DefaultToggleFavoriteUseCase(repository: repository)

        let isFavorite = try await sut.execute(.fixture(id: 1))

        XCTAssertFalse(isFavorite)
        let favorites = await repository.favorites
        XCTAssertTrue(favorites.isEmpty)
    }

    func test_getFavorites_returnsMostRecentFirst() async throws {
        let repository = InMemoryFavoritesRepository()
        let toggle = DefaultToggleFavoriteUseCase(repository: repository)
        let sut = DefaultGetFavoritesUseCase(repository: repository)

        try await toggle.execute(.fixture(id: 1))
        try await toggle.execute(.fixture(id: 2))

        let favorites = try await sut.execute()
        XCTAssertEqual(favorites.map(\.id), [2, 1])
    }

    func test_getFavoriteIDs_returnsSetOfIDs() async throws {
        let repository = InMemoryFavoritesRepository(favorites: [.fixture(id: 3), .fixture(id: 7)])
        let sut = DefaultGetFavoriteIDsUseCase(repository: repository)

        let ids = try await sut.execute()

        XCTAssertEqual(ids, [3, 7])
    }
}
