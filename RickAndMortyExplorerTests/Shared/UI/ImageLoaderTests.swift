import XCTest
@testable import RickAndMortyExplorer

final class ImageLoaderTests: XCTestCase {
    private let url = URL(string: "https://rickandmortyapi.com/api/character/avatar/1.jpeg")!
    private var offlineDirectory: URL!

    override func setUp() {
        super.setUp()
        URLProtocolStub.reset()
        offlineDirectory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() {
        URLProtocolStub.reset()
        try? FileManager.default.removeItem(at: offlineDirectory)
        offlineDirectory = nil
        super.tearDown()
    }

    private func makeSUT(
        policy: RetryPolicy = RetryPolicy(maxRetries: 2, baseDelay: 1, maxDelay: 10),
        sleep: @escaping Sleeper = { _ in },
        now: @escaping @Sendable () -> Date = { Date() }
    ) -> ImageLoader {
        ImageLoader(
            session: URLProtocolStub.makeSession(),
            offlineStore: OfflineImageStore(directory: offlineDirectory),
            policy: policy,
            sleep: sleep,
            now: now
        )
    }

    // MARK: - Carregamento

    func test_image_isCachedInMemoryAfterFirstLoad() async throws {
        URLProtocolStub.stub(data: Self.pngData())
        let sut = makeSUT()

        _ = try await sut.image(for: url)
        _ = try await sut.image(for: url)

        XCTAssertEqual(URLProtocolStub.receivedRequests.count, 1)
        XCTAssertNotNil(sut.cachedImage(for: url))
    }

    func test_image_withInvalidData_throws() async {
        URLProtocolStub.stub(data: Data("not an image".utf8))
        let sut = makeSUT()

        await XCTAssertThrowsErrorAsync(try await sut.image(for: url)) { error in
            XCTAssertEqual(error as? ImageLoaderError, .invalidImageData)
        }
        XCTAssertNil(sut.cachedImage(for: url))
    }

    // MARK: - Rate limit

    func test_image_on429_retriesThenFailsWithRateLimited() async {
        URLProtocolStub.stub(data: Data(), statusCode: 429)
        let recorder = SleepRecorder()
        let fixedNow = Date()
        let sut = makeSUT(sleep: recorder.sleeper, now: { fixedNow })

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
        let sut = makeSUT(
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

    // MARK: - Imagens fixadas (favoritos)

    func test_pinnedImage_loadsWithoutNetworkInANewSession() async throws {
        URLProtocolStub.stub(data: Self.pngData())
        await makeSUT().pinImage(at: url)

        // Novo loader (memória vazia, como num novo launch) e sem conexão.
        URLProtocolStub.reset()
        URLProtocolStub.stub(error: URLError(.notConnectedToInternet))
        let image = try await makeSUT().image(for: url)

        XCTAssertNotNil(image)
        XCTAssertTrue(URLProtocolStub.receivedRequests.isEmpty)
    }

    func test_pinImage_reusesImageAlreadyInMemory() async throws {
        URLProtocolStub.stub(data: Self.pngData())
        let sut = makeSUT()
        _ = try await sut.image(for: url)

        await sut.pinImage(at: url)

        XCTAssertEqual(URLProtocolStub.receivedRequests.count, 1)
        XCTAssertTrue(OfflineImageStore(directory: offlineDirectory).contains(url))
    }

    func test_unpinImage_removesStoredImage() async {
        URLProtocolStub.stub(data: Self.pngData())
        let sut = makeSUT()
        await sut.pinImage(at: url)

        await sut.unpinImage(at: url)

        XCTAssertFalse(OfflineImageStore(directory: offlineDirectory).contains(url))
    }

    private static func pngData() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).pngData { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
    }
}
