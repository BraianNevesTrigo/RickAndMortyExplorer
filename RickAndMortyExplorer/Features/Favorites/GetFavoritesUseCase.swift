import Foundation

protocol GetFavoritesUseCase: Sendable {
    func execute() async throws -> [RMCharacter]
}

struct DefaultGetFavoritesUseCase: GetFavoritesUseCase {
    private let repository: FavoritesRepository

    init(repository: FavoritesRepository) {
        self.repository = repository
    }

    func execute() async throws -> [RMCharacter] {
        try await repository.allFavorites()
    }
}
