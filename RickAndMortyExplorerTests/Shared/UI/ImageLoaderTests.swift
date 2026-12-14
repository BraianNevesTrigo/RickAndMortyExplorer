import XCTest
@testable import RickAndMortyExplorer

final class ImageLoaderTests: XCTestCase {
    private let url = URL(string: "https://rickandmortyapi.com/api/character/avatar/1.jpeg")!
    private var directory: URL!

    override func setUp() {
        super.setUp()
        URLProtocolStub.reset()
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() {
        URLProtocolStub.reset()
        try? FileManager.default.removeItem(at: directory)
        directory = nil
        super.tearDown()
    }

    private func makeSUT(
        policy: RetryPolicy = RetryPolicy(maxRetries: 2, baseDelay: 1, maxDelay: 10),
        sleep: @escaping Sleeper = { _ in }
    ) -> ImageLoader {
        ImageLoader(
            session: URLProtocolStub.makeSession(),
            fileStore: ImageFileStore(directory: directory),
            policy: policy,
            sleep: sleep
        )
    }

    func test_image_downloadsOnceAndKeepsInMemory() async throws {
        URLProtocolStub.stub(data: Self.pngData())
        let sut = makeSUT()

        _ = try await sut.image(for: url)
        _ = try await sut.image(for: url)

        XCTAssertEqual(URLProtocolStub.receivedRequests.count, 1)
        XCTAssertNotNil(sut.cachedImage(for: url))
    }

    func test_image_savedOnDisk_isUsedInsteadOfNetworkInANewSession() async throws {
        URLProtocolStub.stub(data: Self.pngData())
        _ = try await makeSUT().image(for: url)

        // Novo loader (memória vazia, como num novo launch). A rede responde erro,
        // mas a imagem deve vir do disco sem nenhuma requisição.
        URLProtocolStub.reset()
        URLProtocolStub.stub(error: URLError(.notConnectedToInternet))
        let image = try await makeSUT().image(for: url)

        XCTAssertNotNil(image)
        XCTAssertTrue(URLProtocolStub.receivedRequests.isEmpty)
    }

    func test_image_withCorruptedFileOnDisk_downloadsAgain() async throws {
        try ImageFileStore(directory: directory).save(Data("corrompido".utf8), for: url)
        URLProtocolStub.stub(data: Self.pngData())

        _ = try await makeSUT().image(for: url)

        XCTAssertEqual(URLProtocolStub.receivedRequests.count, 1)
    }

    func test_image_withInvalidData_throwsAndSavesNothing() async {
        URLProtocolStub.stub(data: Data("not an image".utf8))
        let sut = makeSUT()

        await XCTAssertThrowsErrorAsync(try await sut.image(for: url)) { error in
            XCTAssertEqual(error as? ImageLoaderError, .invalidImageData)
        }
        XCTAssertNil(ImageFileStore(directory: directory).data(for: url))
    }

    func test_image_on429_retriesThenFailsWithRateLimited() async {
        URLProtocolStub.stub(data: Data(), statusCode: 429)
        let recorder = SleepRecorder()
        let sut = makeSUT(sleep: recorder.sleeper)

        await XCTAssertThrowsErrorAsync(try await sut.image(for: url)) { error in
            XCTAssertEqual(error as? ImageLoaderError, .rateLimited)
        }
        XCTAssertEqual(URLProtocolStub.receivedRequests.count, 3)
        XCTAssertEqual(recorder.delays, [1, 2])
    }

    func test_image_on429_respectsRetryAfter() async {
        URLProtocolStub.stub(data: Data(), statusCode: 429, headers: ["Retry-After": "5"])
        let recorder = SleepRecorder()
        let sut = makeSUT(policy: RetryPolicy(maxRetries: 1, baseDelay: 1, maxDelay: 10), sleep: recorder.sleeper)

        _ = try? await sut.image(for: url)

        XCTAssertEqual(recorder.delays, [5])
    }

    private static func pngData() -> Data {
        UIGraphicsImageRenderer(size: CGSize(width: 2, height: 2)).pngData { context in
            UIColor.green.setFill()
            context.fill(CGRect(x: 0, y: 0, width: 2, height: 2))
        }
    }
}
