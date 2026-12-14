import UIKit
import os

enum ImageLoaderError: Error, Equatable {
    case rateLimited
    case invalidResponse(statusCode: Int)
    case invalidImageData
}

/// Carrega as imagens dos personagens: memória → disco → rede.
///
/// Toda imagem baixada é salva em disco (`ImageFileStore`) e, a partir daí, nunca mais é
/// pedida à API, com ou sem internet. Isso resolve três coisas de uma vez:
/// - lista e favoritos mostram as imagens offline;
/// - menos requisições ao servidor, que tem rate limit por IP;
/// - rolagem fluida: as imagens já decodificadas ficam em memória (`NSCache`).
///
/// O limite de downloads simultâneos é da própria `URLSession` (`httpMaximumConnectionsPerHost`),
/// e um 429 é repetido com a mesma `RetryPolicy` usada nas requisições da API.
actor ImageLoader {
    static let shared = ImageLoader()

    /// `NSCache` é thread-safe, por isso pode ser lido de forma síncrona fora do actor
    /// (a View usa isso para mostrar a imagem já no primeiro frame, sem placeholder).
    nonisolated(unsafe) private let memoryCache = NSCache<NSURL, UIImage>()
    private let fileStore: ImageFileStore
    private let session: URLSession
    private let policy: RetryPolicy
    private let sleep: Sleeper
    private let logger = Logger(subsystem: "com.braianneves.RickAndMortyExplorer", category: "ImageLoader")

    init(
        session: URLSession = ImageLoader.makeSession(),
        fileStore: ImageFileStore = ImageFileStore(),
        policy: RetryPolicy = RetryPolicy(),
        sleep: @escaping Sleeper = Sleepers.live
    ) {
        self.session = session
        self.fileStore = fileStore
        self.policy = policy
        self.sleep = sleep
        memoryCache.countLimit = 300
    }

    static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        // Fila nativa da URLSession: no máximo 3 downloads ao mesmo tempo.
        configuration.httpMaximumConnectionsPerHost = 3
        // Sem o timeout curto da API: o relógio do timeout corre enquanto a requisição
        // espera na fila das 3 conexões, e com a lista cheia as últimas imagens falhariam
        // só por esperar a vez. Fica o padrão da URLSession (60s).
        // O cache em disco é o ImageFileStore; não precisa de um segundo.
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }

    nonisolated func cachedImage(for url: URL) -> UIImage? {
        memoryCache.object(forKey: url as NSURL)
    }

    func image(for url: URL) async throws -> UIImage {
        if let cached = cachedImage(for: url) {
            return cached
        }
        if let stored = fileStore.data(for: url), let image = await decode(stored) {
            memoryCache.setObject(image, forKey: url as NSURL)
            return image
        }

        let data: Data
        do {
            data = try await download(url)
        } catch {
            if !Task.isCancelled {
                logger.error("Falha ao baixar \(url.lastPathComponent, privacy: .public): \(String(describing: error), privacy: .public)")
            }
            throw error
        }
        try? fileStore.save(data, for: url)
        guard let image = await decode(data) else {
            throw ImageLoaderError.invalidImageData
        }
        memoryCache.setObject(image, forKey: url as NSURL)
        return image
    }

    private func download(_ url: URL) async throws -> Data {
        var retry = 0
        while true {
            let (data, response) = try await session.data(from: url)
            let httpResponse = response as? HTTPURLResponse
            let statusCode = httpResponse?.statusCode ?? 200

            if statusCode == 429 {
                guard retry < policy.maxRetries else {
                    logger.error("Rate limit persistente para \(url.lastPathComponent, privacy: .public)")
                    throw ImageLoaderError.rateLimited
                }
                let retryAfter = httpResponse.flatMap { URLSessionHTTPClient.retryAfter(from: $0) }
                try await sleep(policy.delay(forRetry: retry, retryAfter: retryAfter))
                retry += 1
                continue
            }
            guard (200..<300).contains(statusCode) else {
                logger.error("Status \(statusCode) ao baixar \(url.lastPathComponent, privacy: .public)")
                throw ImageLoaderError.invalidResponse(statusCode: statusCode)
            }
            guard UIImage(data: data) != nil else {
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
}
