import Foundation
import Observation

/// O personagem chega completo pela rota (a lista já tem todos os dados),
/// então o detalhe abre instantaneamente e só consulta o estado de favorito.
@MainActor
@Observable
final class CharacterDetailViewModel {
    let character: RMCharacter
    private(set) var isFavorite = false
    private(set) var isUpdatingFavorite = false
    var isShowingFavoriteError = false

    private let getFavoriteIDs: any GetFavoriteIDsUseCase
    private let toggleFavorite: any ToggleFavoriteUseCase

    init(
        character: RMCharacter,
        getFavoriteIDs: any GetFavoriteIDsUseCase,
        toggleFavorite: any ToggleFavoriteUseCase
    ) {
        self.character = character
        self.getFavoriteIDs = getFavoriteIDs
        self.toggleFavorite = toggleFavorite
    }

    func onAppear() async {
        let ids = (try? await getFavoriteIDs.execute()) ?? []
        isFavorite = ids.contains(character.id)
    }

    func toggleFavoriteTapped() async {
        guard !isUpdatingFavorite else { return }
        isUpdatingFavorite = true
        defer { isUpdatingFavorite = false }

        do {
            isFavorite = try await toggleFavorite.execute(character)
        } catch {
            isShowingFavoriteError = true
        }
    }
}
