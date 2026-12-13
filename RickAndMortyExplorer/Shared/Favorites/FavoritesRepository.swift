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
/// (não só o ID) e pede ao `imageCache` que guarde a imagem, para a aba de favoritos
/// funcionar sem rede.
actor LocalFavoritesRepository: FavoritesRepository {
    private let store: JSONFileStore<[CharacterRecord]>
    private let imageCache: (any FavoriteImageCaching)?
    private var cachedFavorites: [RMCharacter]?

    init(
        fileURL: URL = StorageLocation.file(named: "favorites.json"),
        imageCache: (any FavoriteImageCaching)? = nil
    ) {
        self.store = JSONFileStore(fileURL: fileURL)
        self.imageCache = imageCache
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
        if let url = character.imageURL {
            await imageCache?.pinImage(at: url)
        }
    }

    func remove(id: Int) async throws {
        var favorites = try loadFavorites()
        let removedImageURL = favorites.first(where: { $0.id == id })?.imageURL
        favorites.removeAll { $0.id == id }
        try persist(favorites)
        if let removedImageURL {
            await imageCache?.unpinImage(at: removedImageURL)
        }
    }

    private func loadFavorites() throws -> [RMCharacter] {
        if let cachedFavorites {
            return cachedFavorites
        }
        let favorites = (try store.load() ?? []).map(\.domain)
        cachedFavorites = favorites
        pinMissingImages(of: favorites)
        return favorites
    }

    /// Na primeira leitura, garante em segundo plano que todos os favoritos tenham a imagem
    /// guardada (inclui favoritos salvos antes desse recurso existir). Quem já tem é ignorado.
    private func pinMissingImages(of favorites: [RMCharacter]) {
        guard let imageCache else { return }
        let urls = favorites.compactMap(\.imageURL)
        guard !urls.isEmpty else { return }
        Task {
            for url in urls {
                await imageCache.pinImage(at: url)
            }
        }
    }

    private func persist(_ favorites: [RMCharacter]) throws {
        try store.save(favorites.map { CharacterRecord($0) })
        cachedFavorites = favorites
    }
}
