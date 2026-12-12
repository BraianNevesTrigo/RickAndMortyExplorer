import Foundation

/// Armazenamento local dos personagens favoritos.
protocol FavoritesRepository: Sendable {
    /// Favoritos do mais recente para o mais antigo.
    func allFavorites() async throws -> [RMCharacter]
    func isFavorite(id: Int) async throws -> Bool
    func add(_ character: RMCharacter) async throws
    func remove(id: Int) async throws
}
