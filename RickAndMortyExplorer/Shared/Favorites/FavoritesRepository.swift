import Foundation

/// Armazenamento local dos personagens favoritos.
protocol FavoritesRepository: Sendable {
    /// Favoritos do mais recente para o mais antigo.
    func allFavorites() async throws -> [RMCharacter]
    func isFavorite(id: Int) async throws -> Bool
    func add(_ character: RMCharacter) async throws
    func remove(id: Int) async throws
}

/// Favoritos salvos em um arquivo JSON local.
///
/// É um `actor` para serializar leituras e escritas: dois toques rápidos no botão de
/// favorito nunca gravam o arquivo ao mesmo tempo. Guarda o personagem completo
/// (não só o ID) para a aba de favoritos funcionar sem rede. As imagens ficam no disco
/// pelo `ImageLoader`, como todas as outras.
actor LocalFavoritesRepository: FavoritesRepository {
    private let store: JSONFileStore<[CharacterRecord]>
    private var cachedFavorites: [RMCharacter]?

    init(fileURL: URL = StorageLocation.file(named: "favorites.json")) {
        self.store = JSONFileStore(fileURL: fileURL)
    }

    func allFavorites() async throws -> [RMCharacter] {
        try loadFavorites()
    }

    func isFavorite(id: Int) async throws -> Bool {
        try loadFavorites().contains { $0.id == id }
    }

    func add(_ character: RMCharacter) async throws {
        var favorites = try loadFavorites()
        guard !favorites.contains(where: { $0.id == character.id }) else { return }
        favorites.insert(character, at: 0)
        try persist(favorites)
    }

    func remove(id: Int) async throws {
        var favorites = try loadFavorites()
        favorites.removeAll { $0.id == id }
        try persist(favorites)
    }

    private func loadFavorites() throws -> [RMCharacter] {
        if let cachedFavorites {
            return cachedFavorites
        }
        let favorites = (try store.load() ?? []).map(\.domain)
        cachedFavorites = favorites
        return favorites
    }

    private func persist(_ favorites: [RMCharacter]) throws {
        try store.save(favorites.map { CharacterRecord($0) })
        cachedFavorites = favorites
    }
}
