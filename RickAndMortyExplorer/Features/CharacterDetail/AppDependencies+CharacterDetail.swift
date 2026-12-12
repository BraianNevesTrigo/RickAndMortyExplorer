import Foundation

/// Fábrica de ViewModels compartilhadas entre fluxos (o detalhe abre tanto da lista quanto dos favoritos).
extension AppDependencies {
    @MainActor
    func makeCharacterDetailViewModel(for character: RMCharacter) -> CharacterDetailViewModel {
        CharacterDetailViewModel(
            character: character,
            getFavoriteIDs: getFavoriteIDs,
            toggleFavorite: toggleFavorite
        )
    }
}
