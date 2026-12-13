import Foundation

/// Composition root: o único lugar que conhece as implementações concretas.
/// As camadas de apresentação recebem apenas os protocolos dos casos de uso.
struct AppDependencies: Sendable {
    let fetchCharacters: any FetchCharactersUseCase
    let toggleFavorite: any ToggleFavoriteUseCase
    let getFavorites: any GetFavoritesUseCase
    let getFavoriteIDs: any GetFavoriteIDsUseCase

    init(
        characterRepository: any CharacterRepository,
        favoritesRepository: any FavoritesRepository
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
