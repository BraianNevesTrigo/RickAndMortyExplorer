import UIKit

enum ImageLoaderError: Error {
    case invalidResponse
}

/// Carrega as imagens dos personagens.
///
/// Os avatares vêm do mesmo servidor da API, que tem rate limit. Com `AsyncImage`, cada
/// célula disparava um download sem limite e baixava de novo ao reaparecer, e a
/// paginação começava a receber 429. Aqui:
/// - **Cache em memória** (`NSCache`) das imagens já decodificadas: voltar a rolar não gera requisição.
/// - **Cache em disco** (`URLCache` + `.returnCacheDataElseLoad`): avatares não mudam, então
///   o cache é usado mesmo entre execuções do app.
/// - **No máximo 4 downloads simultâneos** (`AsyncSemaphore`); células que saem da tela
///   antes da vez delas são canceladas e não baixam nada.
/// - **Retry em 429**, com a mesma política do cliente HTTP.
actor ImageLoader {
    static let shared = ImageLoader()

    /// `NSCache` é thread-safe, por isso pode ser lido de forma síncrona fora do actor
    /// (a View usa isso para mostrar a imagem já no primeiro frame, sem placeholder).
    nonisolated(unsafe) private let memoryCache = NSCache<NSURL, UIImage>()
    private let session: URLSession
    private let semaphore: AsyncSemaphore
    private let policy: RetryPolicy
    private let sleep: Sleeper

    init(
        session: URLSession = ImageLoader.makeSession(),
        maxConcurrentDownloads: Int = 4,
        policy: RetryPolicy = RetryPolicy(maxRetries: 2),
        sleep: @escaping Sleeper = Sleepers.live
    ) {
        self.session = session
        self.semaphore = AsyncSemaphore(value: maxConcurrentDownloads)
        self.policy = policy
        self.sleep = sleep
        memoryCache.countLimit = 300
    }

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(memoryCapacity: 20 * 1024 * 1024, diskCapacity: 200 * 1024 * 1024)
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: configuration)
    }

    nonisolated func cachedImage(for url: URL) -> UIImage? {
        memoryCache.object(forKey: url as NSURL)
    }

    func image(for url: URL) async throws -> UIImage {
        if let cached = cachedImage(for: url) {
            return cached
        }

        try await semaphore.wait()
        let result: Result<UIImage, Error>
        do {
            let downloaded = try await download(url)
            result = .success(downloaded)
        } catch {
            result = .failure(error)
        }
        await semaphore.signal()

        let image = try result.get()
        memoryCache.setObject(image, forKey: url as NSURL)
        return image
    }

    private func download(_ url: URL) async throws -> UIImage {
        var retry = 0
        while true {
            let (data, response) = try await session.data(from: url)
            let httpResponse = response as? HTTPURLResponse
            let statusCode = httpResponse?.statusCode ?? 200

            if statusCode == 429, retry < policy.maxRetries {
                let retryAfter = httpResponse.flatMap { URLSessionHTTPClient.retryAfter(from: $0) }
                try await sleep(policy.delay(forRetry: retry, retryAfter: retryAfter))
                retry += 1
                continue
            }

            guard (200..<300).contains(statusCode), let image = UIImage(data: data) else {
                throw ImageLoaderError.invalidResponse
            }
            // Decodifica fora da main thread para não travar a rolagem.
            return await image.byPreparingForDisplay() ?? image
        }
    }
}
