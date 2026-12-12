import SwiftUI

@main
@MainActor
struct RickAndMortyExplorerApp: App {
    @State private var coordinator: CharactersCoordinator

    init() {
        // Cache maior para as imagens carregadas pelo AsyncImage (usa URLSession.shared).
        URLCache.shared = URLCache(memoryCapacity: 50 * 1024 * 1024, diskCapacity: 200 * 1024 * 1024)
        _coordinator = State(initialValue: CharactersCoordinator(dependencies: .live()))
    }

    var body: some Scene {
        WindowGroup {
            CharactersFlowView(coordinator: coordinator)
        }
    }
}
