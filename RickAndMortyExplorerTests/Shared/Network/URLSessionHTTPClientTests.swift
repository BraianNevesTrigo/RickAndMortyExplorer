import XCTest
@testable import RickAndMortyExplorer

final class URLSessionHTTPClientTests: XCTestCase {
    private var sut: URLSessionHTTPClient!

    override func setUp() {
        super.setUp()
        URLProtocolStub.reset()
        sut = URLSessionHTTPClient(
            baseURL: URL(string: "https://rickandmortyapi.com/api")!,
            session: URLProtocolStub.makeSession()
        )
    }

    override func tearDown() {
        URLProtocolStub.reset()
        sut = nil
        super.tearDown()
    }

    func test_get_buildsRequestWithPathAndQueryItems() async throws {
        URLProtocolStub.stub(data: CharacterJSON.pageWithNext)

        _ = try await sut.get(CharacterEndpoints.list(CharacterQuery(name: "rick", page: 2)), as: CharacterPageDTO.self)

        let request = try XCTUnwrap(URLProtocolStub.receivedRequests.first)
        let components = try XCTUnwrap(request.url.flatMap { URLComponents(url: $0, resolvingAgainstBaseURL: false) })
        XCTAssertEqual(request.httpMethod, "GET")
        XCTAssertEqual(components.path, "/api/character")
        XCTAssertEqual(Set(components.queryItems ?? []), [
            URLQueryItem(name: "page", value: "2"),
            URLQueryItem(name: "name", value: "rick")
        ])
    }

    func test_get_decodesSuccessfulResponse() async throws {
        URLProtocolStub.stub(data: CharacterJSON.pageWithNext)

        let dto = try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)

        XCTAssertEqual(dto.results.count, 2)
        XCTAssertEqual(dto.results.first?.name, "Rick Sanchez")
    }

    func test_get_throwsHTTPStatusForNon2xxResponse() async {
        URLProtocolStub.stub(data: Data(), statusCode: 500)

        await XCTAssertThrowsErrorAsync(try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)) { error in
            XCTAssertEqual(error as? APIError, .httpStatus(500))
        }
    }

    func test_get_throwsRateLimitedWithRetryAfterOn429() async {
        URLProtocolStub.stub(data: Data(), statusCode: 429, headers: ["Retry-After": "3"])

        await XCTAssertThrowsErrorAsync(try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)) { error in
            XCTAssertEqual(error as? APIError, .rateLimited(retryAfter: 3))
        }
    }

    func test_get_throwsRateLimitedWithoutRetryAfterWhenHeaderIsMissing() async {
        URLProtocolStub.stub(data: Data(), statusCode: 429)

        await XCTAssertThrowsErrorAsync(try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)) { error in
            XCTAssertEqual(error as? APIError, .rateLimited(retryAfter: nil))
        }
    }

    func test_get_throwsNoConnectionWhenOffline() async {
        URLProtocolStub.stub(error: URLError(.notConnectedToInternet))

        await XCTAssertThrowsErrorAsync(try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)) { error in
            XCTAssertEqual(error as? APIError, .noConnection)
        }
    }

    func test_get_throwsDecodingForInvalidJSON() async {
        URLProtocolStub.stub(data: Data("{ invalid }".utf8))

        await XCTAssertThrowsErrorAsync(try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)) { error in
            XCTAssertEqual(error as? APIError, .decoding)
        }
    }
}
