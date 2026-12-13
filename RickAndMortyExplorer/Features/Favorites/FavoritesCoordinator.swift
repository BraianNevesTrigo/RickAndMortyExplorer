import SwiftUI

@MainActor
protocol FavoritesNavigating: AnyObject {
    func showDetail(for character: RMCharacter)
}

/// Fluxo da aba "Favoritos": lista de favoritos → detalhe.
@MainActor
@Observable
final class FavoritesCoordinator: Coordinator {
    enum Route: Hashable {
        case characterDetail(RMCharacter)
    }

    var path: [Route] = []

    let favoritesViewModel: FavoritesViewModel
    @ObservationIgnored private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        self.favoritesViewModel = FavoritesViewModel(
            getFavorites: dependencies.getFavorites,
            toggleFavorite: dependencies.toggleFavorite
        )
        favoritesViewModel.navigator = self
    }

    @ViewBuilder
    func destination(for route: Route) -> some View {
        switch route {
        case .characterDetail(let character):
            CharacterDetailView(viewModel: dependencies.makeCharacterDetailViewModel(for: character))
        }
    }
}

extension FavoritesCoordinator: FavoritesNavigating {
    func showDetail(for character: RMCharacter) {
        push(.characterDetail(character))
    }
}

struct FavoritesFlowView: View {
    @Bindable var coordinator: FavoritesCoordinator

    var body: some View {
        NavigationStack(path: $coordinator.path) {
            FavoritesView(viewModel: coordinator.favoritesViewModel)
                .navigationDestination(for: FavoritesCoordinator.Route.self) { route in
                    coordinator.destination(for: route)
                }
        }
    }
}
