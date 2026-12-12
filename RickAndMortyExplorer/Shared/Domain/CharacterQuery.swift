import Foundation

/// Parâmetros de busca da lista de personagens.
struct CharacterQuery: Equatable, Sendable {
    var name: String
    /// `nil` = todos os status.
    var status: CharacterStatus?
    var page: Int

    init(name: String = "", status: CharacterStatus? = nil, page: Int = 1) {
        self.name = name
        self.status = status
        self.page = page
    }
}
