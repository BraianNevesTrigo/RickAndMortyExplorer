import Foundation

/// Guarda a última lista carregada para exibição offline.
protocol CharacterListCaching: Sendable {
    func save(_ page: CharacterPage, number: Int) async
    func page(number: Int) async -> CharacterPage?
}

/// Cache em arquivo JSON das páginas da lista sem filtros.
///
/// Ao salvar a página 1 o cache é reiniciado: ele sempre representa
/// "a última lista que o usuário viu", com as páginas que ele chegou a rolar.
actor FileCharacterListCache: CharacterListCaching {
    private struct Snapshot: Codable {
        var pages: [CachedPage]
    }

    private struct CachedPage: Codable {
        let number: Int
        let characters: [CharacterRecord]
        let hasNextPage: Bool
    }

    private let store: JSONFileStore<Snapshot>
    private var snapshot: Snapshot?

    init(fileURL: URL = StorageLocation.file(named: "character-list-cache.json")) {
        // É cache (pode ser baixado de novo), então fica fora do backup do iCloud.
        self.store = JSONFileStore(fileURL: fileURL, excludedFromBackup: true)
    }

    func save(_ page: CharacterPage, number: Int) async {
        var updated = number == 1 ? Snapshot(pages: []) : loadSnapshot()
        updated.pages.removeAll { $0.number >= number }
        updated.pages.append(
            CachedPage(
                number: number,
                characters: page.characters.map { CharacterRecord($0) },
                hasNextPage: page.hasNextPage
            )
        )
        snapshot = updated
        // Falha ao gravar o cache não deve afetar o fluxo online.
        try? store.save(updated)
    }

    func page(number: Int) async -> CharacterPage? {
        guard let cached = loadSnapshot().pages.first(where: { $0.number == number }) else {
            return nil
        }
        return CharacterPage(
            characters: cached.characters.map(\.domain),
            hasNextPage: cached.hasNextPage,
            isFromCache: true
        )
    }

    private func loadSnapshot() -> Snapshot {
        if let snapshot {
            return snapshot
        }
        let result = (try? store.load()) ?? Snapshot(pages: [])
        snapshot = result
        return result
    }
}
