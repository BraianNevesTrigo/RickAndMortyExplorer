import Foundation
@testable import RickAndMortyExplorer

/// Implementação em memória de `FavoritesRepository` para testes.
actor InMemoryFavoritesRepository: FavoritesRepository {
    private(set) var favorites: [RMCharacter]
    var errorToThrow: Error?

    init(favorites: [RMCharacter] = []) {
        self.favorites = favorites
    }

    func setError(_ error: Error?) {
        errorToThrow = error
    }

    func allFavorites() async throws -> [RMCharacter] {
        try throwIfNeeded()
        return favorites
    }

    func isFavorite(id: Int) async throws -> Bool {
        try throwIfNeeded()
        return favorites.contains { $0.id == id }
    }

    func add(_ character: RMCharacter) async throws {
        try throwIfNeeded()
        favorites.insert(character, at: 0)
    }

    func remove(id: Int) async throws {
        try throwIfNeeded()
        favorites.removeAll { $0.id == id }
    }

    private func throwIfNeeded() throws {
        if let errorToThrow { throw errorToThrow }
    }
}
