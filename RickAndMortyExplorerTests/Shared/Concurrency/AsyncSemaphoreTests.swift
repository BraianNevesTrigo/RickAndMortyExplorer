import XCTest
@testable import RickAndMortyExplorer

final class AsyncSemaphoreTests: XCTestCase {
    func test_wait_succeedsImmediatelyWhileThereArePermits() async throws {
        let sut = AsyncSemaphore(value: 2)

        try await sut.wait()
        try await sut.wait()
    }

    func test_signal_resumesWaitingTask() async throws {
        let sut = AsyncSemaphore(value: 1)
        try await sut.wait()

        let waiter = Task { try await sut.wait() }
        try await Task.sleep(nanoseconds: 50_000_000)
        await sut.signal()

        try await waiter.value
    }

    func test_wait_whenCancelled_throwsCancellationError() async throws {
        let sut = AsyncSemaphore(value: 0)

        let waiter = Task { try await sut.wait() }
        try await Task.sleep(nanoseconds: 50_000_000)
        waiter.cancel()

        do {
            try await waiter.value
            XCTFail("Era esperado CancellationError")
        } catch {
            XCTAssertTrue(error is CancellationError)
        }
    }
}
