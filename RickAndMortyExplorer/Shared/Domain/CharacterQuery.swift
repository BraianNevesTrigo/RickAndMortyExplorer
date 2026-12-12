import Foundation

/// Parâmetros de busca da lista de personagens.
struct CharacterQuery: Equatable, Sendable {
    var name: String
    var page: Int

    init(name: String = "", page: Int = 1) {
        self.name = name
        self.page = page
    }
}
