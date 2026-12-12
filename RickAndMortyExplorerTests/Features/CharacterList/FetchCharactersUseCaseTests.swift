import XCTest
@testable import RickAndMortyExplorer

final class FetchCharactersUseCaseTests: XCTestCase {
    func test_execute_trimsNameBeforeQueryingRepository() async throws {
        let repository = CharacterRepositoryMock()
        let sut = DefaultFetchCharactersUseCase(repository: repository)

        _ = try await sut.execute(CharacterQuery(name: "  rick \n", page: 2))

        XCTAssertEqual(repository.receivedQueries, [CharacterQuery(name: "rick", page: 2)])
    }

    func test_execute_clampsPageToAtLeastOne() async throws {
        let repository = CharacterRepositoryMock()
        let sut = DefaultFetchCharactersUseCase(repository: repository)

        _ = try await sut.execute(CharacterQuery(name: "", page: 0))

        XCTAssertEqual(repository.receivedQueries.first?.page, 1)
    }

    func test_execute_returnsRepositoryPage() async throws {
        let repository = CharacterRepositoryMock()
        let expected = CharacterPage.fixture(ids: 1...3, hasNextPage: true)
        repository.result = .success(expected)
        let sut = DefaultFetchCharactersUseCase(repository: repository)

        let page = try await sut.execute(CharacterQuery())

        XCTAssertEqual(page, expected)
    }

    func test_execute_propagatesRepositoryError() async {
        let repository = CharacterRepositoryMock()
        repository.result = .failure(DomainError.noConnection)
        let sut = DefaultFetchCharactersUseCase(repository: repository)

        await XCTAssertThrowsErrorAsync(try await sut.execute(CharacterQuery())) { error in
            XCTAssertEqual(error as? DomainError, .noConnection)
        }
    }
}
