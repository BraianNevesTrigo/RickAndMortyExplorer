import Foundation

/// Base dos coordinators de fluxo.
///
/// Cada fluxo é dono da sua pilha de navegação (`path`), ligada a uma `NavigationStack`.
/// As telas não sabem para onde vão: a ViewModel avisa o coordinator por um protocolo
/// e ele decide qual rota empilhar. Isso deixa a navegação testável sem UI.
@MainActor
protocol Coordinator: AnyObject {
    associatedtype Route: Hashable

    var path: [Route] { get set }
}

extension Coordinator {
    func push(_ route: Route) {
        path.append(route)
    }

    func pop() {
        _ = path.popLast()
    }

    func popToRoot() {
        path.removeAll()
    }
}
