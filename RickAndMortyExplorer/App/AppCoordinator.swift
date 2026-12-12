import SwiftUI

/// Coordinator raiz: monta as abas e é dono dos coordinators de cada fluxo.
@MainActor
@Observable
final class AppCoordinator {
    enum Tab: Hashable {
        case characters
        case favorites
    }

    var selectedTab: Tab = .characters

    let charactersCoordinator: CharactersCoordinator
    let favoritesCoordinator: FavoritesCoordinator

    init(dependencies: AppDependencies) {
        charactersCoordinator = CharactersCoordinator(dependencies: dependencies)
        favoritesCoordinator = FavoritesCoordinator(dependencies: dependencies)
    }
}

struct AppCoordinatorView: View {
    @Bindable var coordinator: AppCoordinator

    var body: some View {
        TabView(selection: $coordinator.selectedTab) {
            CharactersFlowView(coordinator: coordinator.charactersCoordinator)
                .tabItem { Label("Personagens", systemImage: "person.3") }
                .tag(AppCoordinator.Tab.characters)

            FavoritesFlowView(coordinator: coordinator.favoritesCoordinator)
                .tabItem { Label("Favoritos", systemImage: "heart") }
                .tag(AppCoordinator.Tab.favorites)
        }
    }
}
