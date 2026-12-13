import XCTest
@testable import RickAndMortyExplorer

final class RetryingHTTPClientTests: XCTestCase {
    func test_get_retriesAfterRateLimitAndSucceeds() async throws {
        let wrapped = SequencedHTTPClientStub(results: [
            .failure(APIError.rateLimited(retryAfter: 2)),
            .success(CharacterJSON.lastPage)
        ])
        let recorder = SleepRecorder()
        let sut = RetryingHTTPClient(wrapping: wrapped, sleep: recorder.sleeper)

        _ = try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)

        XCTAssertEqual(wrapped.callCount, 2)
        XCTAssertEqual(recorder.delays, [2])
    }

    func test_get_usesExponentialBackoffAndGivesUpAfterMaxRetries() async {
        let wrapped = SequencedHTTPClientStub(results: Array(
            repeating: .failure(APIError.rateLimited(retryAfter: nil)),
            count: 4
        ))
        let recorder = SleepRecorder()
        let sut = RetryingHTTPClient(
            wrapping: wrapped,
            policy: RetryPolicy(maxRetries: 3, baseDelay: 1, maxDelay: 10),
            sleep: recorder.sleeper
        )

        await XCTAssertThrowsErrorAsync(try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)) { error in
            XCTAssertEqual(error as? APIError, .rateLimited(retryAfter: nil))
        }
        XCTAssertEqual(wrapped.callCount, 4)
        XCTAssertEqual(recorder.delays, [1, 2, 4])
    }

    func test_get_doesNotRetryOtherErrors() async {
        let wrapped = SequencedHTTPClientStub(results: [.failure(APIError.noConnection)])
        let recorder = SleepRecorder()
        let sut = RetryingHTTPClient(wrapping: wrapped, sleep: recorder.sleeper)

        await XCTAssertThrowsErrorAsync(try await sut.get(Endpoint(path: "character"), as: CharacterPageDTO.self)) { error in
            XCTAssertEqual(error as? APIError, .noConnection)
        }
        XCTAssertEqual(wrapped.callCount, 1)
        XCTAssertTrue(recorder.delays.isEmpty)
    }

    func test_retryPolicy_capsDelayAtMaximum() {
        let policy = RetryPolicy(maxRetries: 5, baseDelay: 1, maxDelay: 5)

        XCTAssertEqual(policy.delay(forRetry: 4, retryAfter: nil), 5)
        XCTAssertEqual(policy.delay(forRetry: 0, retryAfter: 60), 5)
    }
}
