import Foundation

/// IDs favoritados, usados para marcar personagens na lista e no detalhe.
protocol GetFavoriteIDsUseCase: Sendable {
    func execute() async throws -> Set<Int>
}

struct DefaultGetFavoriteIDsUseCase: GetFavoriteIDsUseCase {
    private let repository: any FavoritesRepository

    init(repository: any FavoritesRepository) {
        self.repository = repository
    }

    func execute() async throws -> Set<Int> {
        let favorites = try await repository.allFavorites()
        return Set(favorites.map(\.id))
    }
}
