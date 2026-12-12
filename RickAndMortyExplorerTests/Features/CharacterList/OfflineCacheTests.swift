import XCTest
@testable import RickAndMortyExplorer

final class OfflineCacheTests: XCTestCase {
    // MARK: - Repositório

    func test_repository_cachesUnfilteredList() async throws {
        let cache = CharacterListCacheSpy()
        let sut = DefaultCharacterRepository(client: HTTPClientStub(result: .success(CharacterJSON.pageWithNext)), cache: cache)

        _ = try await sut.fetchCharacters(query: CharacterQuery(page: 1))

        let saved = await cache.savedPages
        XCTAssertEqual(saved[1]?.characters.count, 2)
    }

    func test_repository_doesNotCacheFilteredQueries() async throws {
        let cache = CharacterListCacheSpy()
        let sut = DefaultCharacterRepository(client: HTTPClientStub(result: .success(CharacterJSON.pageWithNext)), cache: cache)

        _ = try await sut.fetchCharacters(query: CharacterQuery(name: "rick"))
        _ = try await sut.fetchCharacters(query: CharacterQuery(status: .alive))

        let saved = await cache.savedPages
        XCTAssertTrue(saved.isEmpty)
    }

    func test_repository_whenOffline_returnsCachedPage() async throws {
        let cache = CharacterListCacheSpy()
        let client = HTTPClientStub(result: .success(CharacterJSON.pageWithNext))
        let sut = DefaultCharacterRepository(client: client, cache: cache)
        _ = try await sut.fetchCharacters(query: CharacterQuery(page: 1))

        client.result = .failure(APIError.noConnection)
        let page = try await sut.fetchCharacters(query: CharacterQuery(page: 1))

        XCTAssertTrue(page.isFromCache)
        XCTAssertEqual(page.characters.count, 2)
    }

    func test_repository_whenOfflineWithoutCache_throwsNoConnection() async {
        let sut = DefaultCharacterRepository(client: HTTPClientStub(result: .failure(APIError.noConnection)), cache: CharacterListCacheSpy())

        await XCTAssertThrowsErrorAsync(try await sut.fetchCharacters(query: CharacterQuery(page: 1))) { error in
            XCTAssertEqual(error as? DomainError, .noConnection)
        }
    }

    func test_repository_whenOfflineOnFilteredQuery_doesNotUseCache() async throws {
        let cache = CharacterListCacheSpy()
        await cache.save(.fixture(ids: 1...3), number: 1)
        let sut = DefaultCharacterRepository(client: HTTPClientStub(result: .failure(APIError.noConnection)), cache: cache)

        await XCTAssertThrowsErrorAsync(try await sut.fetchCharacters(query: CharacterQuery(name: "rick"))) { error in
            XCTAssertEqual(error as? DomainError, .noConnection)
        }
    }

    // MARK: - Cache em arquivo

    func test_fileCache_persistsPagesAcrossInstances() async throws {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("cache.json")
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }

        let cache = FileCharacterListCache(fileURL: fileURL)
        await cache.save(.fixture(ids: 1...20, hasNextPage: true), number: 1)
        await cache.save(.fixture(ids: 21...40, hasNextPage: true), number: 2)

        let reloaded = FileCharacterListCache(fileURL: fileURL)
        let firstPage = await reloaded.page(number: 1)
        let secondPage = await reloaded.page(number: 2)

        XCTAssertEqual(firstPage?.characters.map(\.id), Array(1...20))
        XCTAssertEqual(secondPage?.characters.map(\.id), Array(21...40))
        XCTAssertEqual(firstPage?.isFromCache, true)
    }

    func test_fileCache_savingFirstPageResetsPreviousList() async {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathComponent("cache.json")
        defer { try? FileManager.default.removeItem(at: fileURL.deletingLastPathComponent()) }

        let cache = FileCharacterListCache(fileURL: fileURL)
        await cache.save(.fixture(ids: 1...20, hasNextPage: true), number: 1)
        await cache.save(.fixture(ids: 21...40, hasNextPage: true), number: 2)
        await cache.save(.fixture(ids: 1...20, hasNextPage: true), number: 1)

        let secondPage = await cache.page(number: 2)
        XCTAssertNil(secondPage)
    }
}
