import Foundation

/// Composition root: o único lugar que conhece as implementações concretas.
/// As camadas de apresentação recebem apenas os protocolos dos casos de uso.
struct AppDependencies: Sendable {
    let fetchCharacters: FetchCharactersUseCase
    let toggleFavorite: ToggleFavoriteUseCase
    let getFavorites: GetFavoritesUseCase
    let getFavoriteIDs: GetFavoriteIDsUseCase

    init(
        characterRepository: CharacterRepository,
        favoritesRepository: FavoritesRepository
    ) {
        fetchCharacters = DefaultFetchCharactersUseCase(repository: characterRepository)
        toggleFavorite = DefaultToggleFavoriteUseCase(repository: favoritesRepository)
        getFavorites = DefaultGetFavoritesUseCase(repository: favoritesRepository)
        getFavoriteIDs = DefaultGetFavoriteIDsUseCase(repository: favoritesRepository)
    }

    static func live() -> AppDependencies {
        let client = RetryingHTTPClient(wrapping: URLSessionHTTPClient())
        return AppDependencies(
            characterRepository: DefaultCharacterRepository(client: client, cache: FileCharacterListCache()),
            favoritesRepository: LocalFavoritesRepository(imageCache: ImageLoader.shared)
        )
    }
}
