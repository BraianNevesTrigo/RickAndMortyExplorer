import CryptoKit
import Foundation

/// Imagens guardadas em Application Support, onde o sistema não apaga arquivos
/// (diferente do `URLCache`, que pode ser limpo a qualquer momento).
///
/// Usado para as imagens dos favoritos. O nome de cada arquivo é o SHA-256 da URL.
struct OfflineImageStore: Sendable {
    let directory: URL

    init(directory: URL = StorageLocation.file(named: "offline-images")) {
        self.directory = directory
    }

    func data(for url: URL) -> Data? {
        try? Data(contentsOf: fileURL(for: url))
    }

    func contains(_ url: URL) -> Bool {
        FileManager.default.fileExists(atPath: fileURL(for: url).path)
    }

    func save(_ data: Data, for url: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: fileURL(for: url), options: [.atomic])
    }

    func remove(_ url: URL) {
        try? FileManager.default.removeItem(at: fileURL(for: url))
    }

    private func fileURL(for url: URL) -> URL {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return directory.appendingPathComponent(name)
    }
}
