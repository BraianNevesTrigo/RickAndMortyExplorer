import XCTest
@testable import RickAndMortyExplorer

final class LocalFavoritesRepositoryTests: XCTestCase {
    private var fileURL: URL!

    override func setUp() {
        super.setUp()
        fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("favorites.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent())
        fileURL = nil
        super.tearDown()
    }

    func test_allFavorites_isEmptyWhenNothingWasSaved() async throws {
        let sut = LocalFavoritesRepository(fileURL: fileURL)

        let favorites = try await sut.allFavorites()

        XCTAssertTrue(favorites.isEmpty)
    }

    func test_add_persistsAcrossInstances() async throws {
        let character = RMCharacter.fixture(id: 42, status: .dead, gender: .female)
        try await LocalFavoritesRepository(fileURL: fileURL).add(character)

        let newInstance = LocalFavoritesRepository(fileURL: fileURL)
        let favorites = try await newInstance.allFavorites()

        XCTAssertEqual(favorites, [character])
    }

    func test_add_doesNotDuplicate() async throws {
        let sut = LocalFavoritesRepository(fileURL: fileURL)

        try await sut.add(.fixture(id: 1))
        try await sut.add(.fixture(id: 1))

        let favorites = try await sut.allFavorites()
        XCTAssertEqual(favorites.count, 1)
    }

    func test_remove_deletesOnlyTheGivenCharacter() async throws {
        let sut = LocalFavoritesRepository(fileURL: fileURL)
        try await sut.add(.fixture(id: 1))
        try await sut.add(.fixture(id: 2))

        try await sut.remove(id: 1)

        let isFirstFavorite = try await sut.isFavorite(id: 1)
        let isSecondFavorite = try await sut.isFavorite(id: 2)
        XCTAssertFalse(isFirstFavorite)
        XCTAssertTrue(isSecondFavorite)
    }

    // MARK: - Imagens

    func test_add_pinsCharacterImage() async throws {
        let imageCache = FavoriteImageCacheSpy()
        let sut = LocalFavoritesRepository(fileURL: fileURL, imageCache: imageCache)
        let character = RMCharacter.fixture(id: 1)

        try await sut.add(character)

        let pinned = await imageCache.pinnedURLs
        XCTAssertEqual(pinned, [character.imageURL!])
    }

    func test_remove_unpinsCharacterImage() async throws {
        let imageCache = FavoriteImageCacheSpy()
        let sut = LocalFavoritesRepository(fileURL: fileURL, imageCache: imageCache)
        let character = RMCharacter.fixture(id: 1)
        try await sut.add(character)

        try await sut.remove(id: 1)

        let unpinned = await imageCache.unpinnedURLs
        XCTAssertEqual(unpinned, [character.imageURL!])
    }

    func test_firstLoad_pinsImagesOfExistingFavorites() async throws {
        try await LocalFavoritesRepository(fileURL: fileURL).add(.fixture(id: 7))
        let imageCache = FavoriteImageCacheSpy()
        let sut = LocalFavoritesRepository(fileURL: fileURL, imageCache: imageCache)

        _ = try await sut.allFavorites()

        // A fixação roda em segundo plano; espera até 1s.
        for _ in 0..<20 {
            let hasPinned = await !imageCache.pinnedURLs.isEmpty
            if hasPinned { break }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
        let pinned = await imageCache.pinnedURLs
        XCTAssertEqual(pinned, [RMCharacter.fixture(id: 7).imageURL!])
    }
}
