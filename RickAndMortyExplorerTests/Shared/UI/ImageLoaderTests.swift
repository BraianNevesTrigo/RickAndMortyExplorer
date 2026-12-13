import XCTest
@testable import RickAndMortyExplorer

final class ImageLoaderTests: XCTestCase {
    private let url = URL(string: "https://rickandmortyapi.com/api/character/avatar/1.jpeg")!

    override func setUp() {
        super.setUp()
        URLProtocolStub.reset()
    }

    override func tearDown() {
        URLProtocolStub.reset()
        super.tearDown()
    }

    func test_image_isCachedInMemoryAfterFirstLoad() async throws {
        URLProtocolStub.stub(data: Self.pngData())
        let sut = ImageLoader(session: URLProtocolStub.makeSession())

        _ = try await sut.image(for: url)
        _ = try await sut.image(for: url)

        XCTAssertEqual(URLProtocolStub.receivedRequests.count, 1)
        XCTAssertNotNil(sut.cachedImage(for: url))
    }

    func test_image_withInvalidData_throws() async {
        URLProtocolStub.stub(data: Data("not an image".utf8))
        let sut = ImageLoader(session: URLProtocolStub.makeSession())

        await XCTAssertThrowsErrorAsync(try await sut.image(for: url))
        XCTAssertNil(sut.cachedImage(for: url))
    }

    func test_image_on429_retriesThenFails() async {
        URLProtocolStub.stub(data: Data(), statusCode: 429)
        let recorder = SleepRecorder()
        let sut = ImageLoader(
            session: URLProtocolStub.makeSession(),
            policy: RetryPolicy(maxRetries: 2),
            sleep: recorder.sleeper
        )

        await XCTAssertThrowsErrorAsync(try await sut.image(for: url))
        XCTAssertEqual(URLProtocolStub.receivedRequests.count, 3)
        XCTAssertEqual(recorder.delays, [1, 2])
    }

    private static func pngData() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).pngData { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
    }
}
