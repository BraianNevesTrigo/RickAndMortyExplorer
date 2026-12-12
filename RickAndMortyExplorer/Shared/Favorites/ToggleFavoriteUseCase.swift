import Foundation

protocol ToggleFavoriteUseCase: Sendable {
    /// Alterna o favorito e retorna o novo estado (`true` = favoritado).
    @discardableResult
    func execute(_ character: RMCharacter) async throws -> Bool
}

struct DefaultToggleFavoriteUseCase: ToggleFavoriteUseCase {
    private let repository: any FavoritesRepository

    init(repository: any FavoritesRepository) {
        self.repository = repository
    }

    @discardableResult
    func execute(_ character: RMCharacter) async throws -> Bool {
        if try await repository.isFavorite(id: character.id) {
            try await repository.remove(id: character.id)
            return false
        }
        try await repository.add(character)
        return true
    }
}
