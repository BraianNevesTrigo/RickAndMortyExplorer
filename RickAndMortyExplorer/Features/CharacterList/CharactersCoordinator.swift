import SwiftUI

/// Fluxo da aba "Personagens": lista → detalhe.
@MainActor
@Observable
final class CharactersCoordinator: Coordinator {
    enum Route: Hashable {
        case characterDetail(RMCharacter)
    }

    var path: [Route] = []

    let listViewModel: CharacterListViewModel
    @ObservationIgnored private let dependencies: AppDependencies

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        self.listViewModel = CharacterListViewModel(
            fetchCharacters: dependencies.fetchCharacters,
            getFavoriteIDs: dependencies.getFavoriteIDs
        )
        listViewModel.navigator = self
    }

    @ViewBuilder
    func destination(for route: Route) -> some View {
        switch route {
        case .characterDetail(let character):
            CharacterDetailView(viewModel: makeDetailViewModel(for: character))
        }
    }

    private func makeDetailViewModel(for character: RMCharacter) -> CharacterDetailViewModel {
        CharacterDetailViewModel(
            character: character,
            getFavoriteIDs: dependencies.getFavoriteIDs,
            toggleFavorite: dependencies.toggleFavorite
        )
    }
}

extension CharactersCoordinator: CharacterListNavigating {
    func showDetail(for character: RMCharacter) {
        push(.characterDetail(character))
    }
}

struct CharactersFlowView: View {
    @Bindable var coordinator: CharactersCoordinator

    var body: some View {
        NavigationStack(path: $coordinator.path) {
            CharacterListView(viewModel: coordinator.listViewModel)
                .navigationDestination(for: CharactersCoordinator.Route.self) { route in
                    coordinator.destination(for: route)
                }
        }
    }
}
