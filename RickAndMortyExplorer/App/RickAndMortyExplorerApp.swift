import SwiftUI

@main
@MainActor
struct RickAndMortyExplorerApp: App {
    @State private var coordinator: AppCoordinator

    init() {
        // Cache maior para as imagens carregadas pelo AsyncImage (usa URLSession.shared).
        URLCache.shared = URLCache(memoryCapacity: 50 * 1024 * 1024, diskCapacity: 200 * 1024 * 1024)
        _coordinator = State(initialValue: AppCoordinator(dependencies: .live()))
    }

    var body: some Scene {
        WindowGroup {
            AppCoordinatorView(coordinator: coordinator)
        }
    }
}
