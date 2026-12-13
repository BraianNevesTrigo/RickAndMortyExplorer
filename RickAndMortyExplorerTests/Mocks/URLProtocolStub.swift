import Foundation

/// Intercepta as requisições de uma `URLSession` para testar o cliente HTTP sem rede.
final class URLProtocolStub: URLProtocol {
    struct Stub {
        let data: Data?
        let response: URLResponse?
        let error: Error?
    }

    private static let lock = NSLock()
    private static var stub: Stub?
    private static var requests: [URLRequest] = []

    static var receivedRequests: [URLRequest] {
        lock.lock(); defer { lock.unlock() }
        return requests
    }

    static func stub(
        data: Data? = nil,
        statusCode: Int = 200,
        headers: [String: String]? = nil,
        error: Error? = nil
    ) {
        let response = HTTPURLResponse(
            url: URL(string: "https://rickandmortyapi.com")!,
            statusCode: statusCode,
            httpVersion: nil,
            headerFields: headers
        )
        lock.lock(); defer { lock.unlock() }
        stub = Stub(data: data, response: response, error: error)
    }

    static func reset() {
        lock.lock(); defer { lock.unlock() }
        stub = nil
        requests = []
    }

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [URLProtocolStub.self]
        return URLSession(configuration: configuration)
    }

    override class func canInit(with request: URLRequest) -> Bool { true }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lock.lock()
        Self.requests.append(request)
        let currentStub = Self.stub
        Self.lock.unlock()

        guard let currentStub else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        if let error = currentStub.error {
            client?.urlProtocol(self, didFailWithError: error)
            return
        }
        if let response = currentStub.response {
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
        }
        if let data = currentStub.data {
            client?.urlProtocol(self, didLoad: data)
        }
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
