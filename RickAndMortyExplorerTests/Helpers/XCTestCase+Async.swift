import XCTest

/// Equivalente assíncrono do `XCTAssertThrowsError`, que não aceita `await`.
func XCTAssertThrowsErrorAsync<T>(
    _ expression: @autoclosure () async throws -> T,
    _ message: String = "",
    file: StaticString = #filePath,
    line: UInt = #line,
    _ errorHandler: (Error) -> Void = { _ in }
) async {
    do {
        _ = try await expression()
        XCTFail("Era esperado que um erro fosse lançado. \(message)", file: file, line: line)
    } catch {
        errorHandler(error)
    }
}
