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

        await XCTAssertThrowsErrorAsync(try await sut.image(for: url)) { error in
            XCTAssertEqual(error as? ImageLoaderError, .invalidImageData)
        }
        XCTAssertNil(sut.cachedImage(for: url))
    }

    func test_image_on429_retriesThenFailsWithRateLimited() async {
        URLProtocolStub.stub(data: Data(), statusCode: 429)
        let recorder = SleepRecorder()
        let fixedNow = Date()
        let sut = ImageLoader(
            session: URLProtocolStub.makeSession(),
            policy: RetryPolicy(maxRetries: 2, baseDelay: 1, maxDelay: 10),
            sleep: recorder.sleeper,
            now: { fixedNow }
        )

        await XCTAssertThrowsErrorAsync(try await sut.image(for: url)) { error in
            XCTAssertEqual(error as? ImageLoaderError, .rateLimited)
        }
        XCTAssertEqual(URLProtocolStub.receivedRequests.count, 3)
        XCTAssertEqual(recorder.delays, [1, 2])
    }

    func test_image_after429_otherDownloadsWaitForCooldown() async {
        URLProtocolStub.stub(data: Data(), statusCode: 429, headers: ["Retry-After": "5"])
        let recorder = SleepRecorder()
        let fixedNow = Date()
        let sut = ImageLoader(
            session: URLProtocolStub.makeSession(),
            policy: RetryPolicy(maxRetries: 0, baseDelay: 1, maxDelay: 10),
            sleep: recorder.sleeper,
            now: { fixedNow }
        )
        _ = try? await sut.image(for: url)

        URLProtocolStub.stub(data: Self.pngData())
        let otherURL = URL(string: "https://rickandmortyapi.com/api/character/avatar/2.jpeg")!
        _ = try? await sut.image(for: otherURL)

        XCTAssertEqual(recorder.delays, [5])
        XCTAssertNotNil(sut.cachedImage(for: otherURL))
    }

    private static func pngData() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).pngData { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
    }
}
