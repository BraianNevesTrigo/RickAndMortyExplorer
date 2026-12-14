import Foundation

/// Imagens salvas em disco, um arquivo por imagem. A chave é a própria URL da imagem
/// (codificada para virar um nome de arquivo válido).
///
/// Fica em Application Support, que o sistema não apaga, mas marcado para não entrar no
/// backup do iCloud, já que as imagens podem ser baixadas de novo. O conjunto de avatares
/// da API é finito (cerca de 826 imagens de ~20 KB, uns 20 MB no máximo), então não há limpeza.
struct ImageFileStore: Sendable {
    let directory: URL

    init(directory: URL = StorageLocation.file(named: "images")) {
        self.directory = directory
    }

    func data(for url: URL) -> Data? {
        try? Data(contentsOf: fileURL(for: url))
    }

    func save(_ data: Data, for url: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try directory.excludeFromBackup()
        try data.write(to: fileURL(for: url), options: [.atomic])
    }

    private func fileURL(for url: URL) -> URL {
        let name = url.absoluteString.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
            ?? url.lastPathComponent
        return directory.appendingPathComponent(name)
    }
}
