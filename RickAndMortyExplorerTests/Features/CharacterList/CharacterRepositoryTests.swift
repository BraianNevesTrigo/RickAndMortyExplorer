import XCTest
@testable import RickAndMortyExplorer

final class DefaultCharacterRepositoryTests: XCTestCase {
    func test_fetchCharacters_mapsDTOsToDomain() async throws {
        let client = HTTPClientStub(result: .success(CharacterJSON.pageWithNext))
        let sut = DefaultCharacterRepository(client: client)

        let page = try await sut.fetchCharacters(query: CharacterQuery())

        XCTAssertTrue(page.hasNextPage)
        XCTAssertEqual(page.characters.count, 2)

        let rick = try XCTUnwrap(page.characters.first)
        XCTAssertEqual(rick.id, 1)
        XCTAssertEqual(rick.status, .alive)
        XCTAssertEqual(rick.gender, .male)
        XCTAssertEqual(rick.origin, "Earth (C-137)")
        XCTAssertEqual(rick.location, "Citadel of Ricks")
        XCTAssertEqual(rick.episodeCount, 2)
        XCTAssertEqual(rick.imageURL?.absoluteString, "https://rickandmortyapi.com/api/character/avatar/1.jpeg")

        let princess = try XCTUnwrap(page.characters.last)
        XCTAssertEqual(princess.status, .unknown)
        XCTAssertEqual(princess.gender, .genderless)
    }

    func test_fetchCharacters_reportsNoNextPageOnLastPage() async throws {
        let client = HTTPClientStub(result: .success(CharacterJSON.lastPage))
        let sut = DefaultCharacterRepository(client: client)

        let page = try await sut.fetchCharacters(query: CharacterQuery())

        XCTAssertFalse(page.hasNextPage)
    }

    func test_fetchCharacters_returnsEmptyPageWhenAPIReturns404() async throws {
        let client = HTTPClientStub(result: .failure(APIError.httpStatus(404)))
        let sut = DefaultCharacterRepository(client: client)

        let page = try await sut.fetchCharacters(query: CharacterQuery(name: "xyz"))

        XCTAssertEqual(page, CharacterPage(characters: [], hasNextPage: false))
    }

    func test_fetchCharacters_mapsAPIErrorsToDomainErrors() async {
        let cases: [(APIError, DomainError)] = [
            (.noConnection, .noConnection),
            (.httpStatus(503), .server),
            (.rateLimited(retryAfter: 2), .rateLimited),
            (.decoding, .invalidData),
            (.transport, .unknown)
        ]

        for (apiError, expected) in cases {
            let sut = DefaultCharacterRepository(client: HTTPClientStub(result: .failure(apiError)))
            await XCTAssertThrowsErrorAsync(try await sut.fetchCharacters(query: CharacterQuery())) { error in
                XCTAssertEqual(error as? DomainError, expected, "\(apiError)")
            }
        }
    }

    func test_fetchCharacters_requestsCharacterEndpoint() async throws {
        let client = HTTPClientStub(result: .success(CharacterJSON.lastPage))
        let sut = DefaultCharacterRepository(client: client)

        _ = try await sut.fetchCharacters(query: CharacterQuery(name: "morty", page: 3))

        XCTAssertEqual(client.receivedEndpoints, [CharacterEndpoints.list(CharacterQuery(name: "morty", page: 3))])
    }
}

final class CharacterEndpointsTests: XCTestCase {
    func test_list_withoutFilters_sendsOnlyPage() {
        let endpoint = CharacterEndpoints.list(CharacterQuery(page: 1))

        XCTAssertEqual(endpoint.path, "character")
        XCTAssertEqual(endpoint.queryItems, [URLQueryItem(name: "page", value: "1")])
    }

    func test_list_withNameAndStatus_sendsAllParameters() {
        let endpoint = CharacterEndpoints.list(CharacterQuery(name: "rick", status: .dead, page: 3))

        XCTAssertEqual(endpoint.queryItems, [
            URLQueryItem(name: "page", value: "3"),
            URLQueryItem(name: "name", value: "rick"),
            URLQueryItem(name: "status", value: "dead")
        ])
    }
}
