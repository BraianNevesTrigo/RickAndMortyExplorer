import Foundation

protocol GetFavoritesUseCase: Sendable {
    func execute() async throws -> [RMCharacter]
}

struct DefaultGetFavoritesUseCase: GetFavoritesUseCase {
    private let repository: any FavoritesRepository

    init(repository: any FavoritesRepository) {
        self.repository = repository
    }

    func execute() async throws -> [RMCharacter] {
        try await repository.allFavorites()
    }
}
