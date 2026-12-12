import Foundation
import Observation

@MainActor
protocol FavoritesNavigating: AnyObject {
    func showDetail(for character: RMCharacter)
}

@MainActor
@Observable
final class FavoritesViewModel {
    enum State: Equatable {
        case loading
        case loaded
        case empty
        case error(String)
    }

    private(set) var state: State = .loading
    private(set) var favorites: [RMCharacter] = []

    @ObservationIgnored weak var navigator: FavoritesNavigating?

    private let getFavorites: any GetFavoritesUseCase
    private let toggleFavorite: any ToggleFavoriteUseCase

    init(getFavorites: any GetFavoritesUseCase, toggleFavorite: any ToggleFavoriteUseCase) {
        self.getFavorites = getFavorites
        self.toggleFavorite = toggleFavorite
    }

    /// Recarrega sempre que a tela aparece, para refletir mudanças feitas no detalhe.
    func onAppear() async {
        await load()
    }

    func load() async {
        if favorites.isEmpty {
            state = .loading
        }
        do {
            favorites = try await getFavorites.execute()
            state = favorites.isEmpty ? .empty : .loaded
        } catch {
            state = .error(ErrorMessage.text(for: error))
        }
    }

    func remove(_ character: RMCharacter) async {
        do {
            try await toggleFavorite.execute(character)
        } catch {
            state = .error(ErrorMessage.text(for: error))
            return
        }
        await load()
    }

    func didSelect(_ character: RMCharacter) {
        navigator?.showDetail(for: character)
    }
}
