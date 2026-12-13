import UIKit
import os

enum ImageLoaderError: Error, Equatable {
    case rateLimited
    case invalidResponse(statusCode: Int)
    case invalidImageData
}

/// Carrega as imagens dos personagens.
///
/// Os avatares vêm do mesmo servidor da API, que tem rate limit por IP. Com `AsyncImage`,
/// cada célula disparava um download sem limite e baixava de novo ao reaparecer, e a
/// paginação começava a receber 429. Aqui:
/// - **Cache em memória** (`NSCache`) das imagens já decodificadas: voltar a rolar não gera requisição.
/// - **Cache em disco** (`URLCache` + `.returnCacheDataElseLoad`): avatares não mudam, então
///   o cache é usado mesmo entre execuções do app.
/// - **No máximo 3 downloads simultâneos** (`AsyncSemaphore`); células que saem da tela
///   antes da vez delas são canceladas e não baixam nada.
/// - **Pausa global em 429**: quando um download recebe 429, *todos* esperam o tempo de
///   cooldown antes da próxima requisição, em vez de cada um continuar batendo no servidor.
/// - **Imagens fixadas** (`OfflineImageStore`): as dos favoritos ficam em Application Support
///   e são lidas antes da rede, então a aba de favoritos funciona offline.
actor ImageLoader {
    static let shared = ImageLoader()

    /// `NSCache` é thread-safe, por isso pode ser lido de forma síncrona fora do actor
    /// (a View usa isso para mostrar a imagem já no primeiro frame, sem placeholder).
    nonisolated(unsafe) private let memoryCache = NSCache<NSURL, UIImage>()
    private let session: URLSession
    private let offlineStore: OfflineImageStore
    private let semaphore: AsyncSemaphore
    private let policy: RetryPolicy
    private let sleep: Sleeper
    private let now: @Sendable () -> Date
    private let logger = Logger(subsystem: "com.braianneves.RickAndMortyExplorer", category: "ImageLoader")
    /// Até quando nenhum download deve sair, depois de um 429.
    private var cooldownUntil: Date?

    init(
        session: URLSession = ImageLoader.makeSession(),
        offlineStore: OfflineImageStore = OfflineImageStore(),
        maxConcurrentDownloads: Int = 3,
        policy: RetryPolicy = RetryPolicy(maxRetries: 4, baseDelay: 1, maxDelay: 10),
        sleep: @escaping Sleeper = Sleepers.live,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.session = session
        self.offlineStore = offlineStore
        self.semaphore = AsyncSemaphore(value: maxConcurrentDownloads)
        self.policy = policy
        self.sleep = sleep
        self.now = now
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
        if let pinnedData = offlineStore.data(for: url), let pinned = await decode(pinnedData) {
            memoryCache.setObject(pinned, forKey: url as NSURL)
            return pinned
        }

        let data = try await throttledDownload(url)
        guard let image = await decode(data) else {
            throw ImageLoaderError.invalidImageData
        }
        memoryCache.setObject(image, forKey: url as NSURL)
        return image
    }

    // MARK: - Download

    /// Download respeitando o limite de downloads simultâneos.
    private func throttledDownload(_ url: URL) async throws -> Data {
        try await semaphore.wait()
        let result: Result<Data, Error>
        do {
            let data = try await downloadData(url)
            result = .success(data)
        } catch {
            result = .failure(error)
        }
        await semaphore.signal()
        return try result.get()
    }

    private func downloadData(_ url: URL) async throws -> Data {
        var retry = 0
        while true {
            try await waitForCooldown()

            let (data, response) = try await session.data(from: url)
            let httpResponse = response as? HTTPURLResponse
            let statusCode = httpResponse?.statusCode ?? 200

            if statusCode == 429 {
                let retryAfter = httpResponse.flatMap { URLSessionHTTPClient.retryAfter(from: $0) }
                let delay = policy.delay(forRetry: retry, retryAfter: retryAfter)
                startCooldown(seconds: delay)
                guard retry < policy.maxRetries else {
                    logger.error("Rate limit persistente para \(url.lastPathComponent, privacy: .public)")
                    throw ImageLoaderError.rateLimited
                }
                logger.debug("429 em \(url.lastPathComponent, privacy: .public); nova tentativa em \(delay)s")
                retry += 1
                continue
            }

            guard (200..<300).contains(statusCode) else {
                logger.error("Status \(statusCode) ao baixar \(url.lastPathComponent, privacy: .public)")
                throw ImageLoaderError.invalidResponse(statusCode: statusCode)
            }
            guard UIImage(data: data) != nil else {
                logger.error("Dados inválidos para \(url.lastPathComponent, privacy: .public)")
                throw ImageLoaderError.invalidImageData
            }
            return data
        }
    }

    /// Decodifica fora da main thread para não travar a rolagem.
    private func decode(_ data: Data) async -> UIImage? {
        guard let image = UIImage(data: data) else { return nil }
        return await image.byPreparingForDisplay() ?? image
    }

    private func startCooldown(seconds: TimeInterval) {
        let until = now().addingTimeInterval(seconds)
        if let current = cooldownUntil, current > until { return }
        cooldownUntil = until
    }

    private func waitForCooldown() async throws {
        guard let until = cooldownUntil else { return }
        let remaining = until.timeIntervalSince(now())
        if remaining > 0 {
            try await sleep(remaining)
        }
    }
}

// MARK: - Imagens dos favoritos

extension ImageLoader: FavoriteImageCaching {
    /// Guarda a imagem em disco de forma permanente. Usa o que já estiver disponível
    /// (cache HTTP ou imagem em memória) antes de baixar de novo.
    func pinImage(at url: URL) async {
        guard !offlineStore.contains(url) else { return }
        do {
            let data = try await dataForPinning(url)
            try offlineStore.save(data, for: url)
        } catch {
            logger.error("Não foi possível guardar a imagem de \(url.lastPathComponent, privacy: .public)")
        }
    }

    func unpinImage(at url: URL) async {
        offlineStore.remove(url)
    }

    private func dataForPinning(_ url: URL) async throws -> Data {
        if let cachedData = session.configuration.urlCache?.cachedResponse(for: URLRequest(url: url))?.data,
           UIImage(data: cachedData) != nil {
            return cachedData
        }
        if let image = cachedImage(for: url), let data = image.jpegData(compressionQuality: 0.9) {
            return data
        }
        return try await throttledDownload(url)
    }
}
