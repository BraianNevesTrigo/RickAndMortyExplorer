import Foundation

/// Lê e grava um valor `Codable` em um arquivo JSON.
/// A escrita é atômica para não corromper o arquivo se o app for encerrado no meio.
struct JSONFileStore<Value: Codable>: Sendable {
    let fileURL: URL
    /// `true` para dados que podem ser baixados de novo (cache): ficam fora do backup do iCloud.
    var excludedFromBackup = false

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
        // A escrita atômica cria um arquivo novo, então a marcação é refeita a cada gravação.
        if excludedFromBackup {
            try fileURL.excludeFromBackup()
        }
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

extension URL {
    /// Marca o arquivo ou a pasta para não entrar no backup do iCloud.
    ///
    /// Application Support entra no backup por padrão, e as regras de armazenamento da Apple
    /// pedem que conteúdo que pode ser baixado de novo fique fora dele.
    func excludeFromBackup() throws {
        var url = self
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try url.setResourceValues(values)
    }
}
