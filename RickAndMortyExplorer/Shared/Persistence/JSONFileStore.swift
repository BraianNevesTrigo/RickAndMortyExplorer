import Foundation

/// Lê e grava um valor `Codable` em um arquivo JSON.
/// A escrita é atômica para não corromper o arquivo se o app for encerrado no meio.
struct JSONFileStore<Value: Codable>: Sendable {
    let fileURL: URL

    func load() throws -> Value? {
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            return nil
        }
        let data = try Data(contentsOf: fileURL)
        return try JSONDecoder().decode(Value.self, from: data)
    }

    func save(_ value: Value) throws {
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let data = try JSONEncoder().encode(value)
        try data.write(to: fileURL, options: [.atomic])
    }
}

enum StorageLocation {
    /// Arquivo dentro de Application Support/RickAndMortyExplorer.
    static func file(named name: String) -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return base
            .appendingPathComponent("RickAndMortyExplorer", isDirectory: true)
            .appendingPathComponent(name)
    }
}
