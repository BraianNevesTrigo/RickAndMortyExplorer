import SwiftUI

@main
@MainActor
struct RickAndMortyExplorerApp: App {
    @State private var coordinator: AppCoordinator

    init() {
        _coordinator = State(initialValue: AppCoordinator(dependencies: .live()))
    }

    var body: some Scene {
        WindowGroup {
            AppCoordinatorView(coordinator: coordinator)
        }
    }
}
