import Foundation

enum CharacterEndpoints {
    static func list(_ query: CharacterQuery) -> Endpoint {
        var items = [URLQueryItem(name: "page", value: String(query.page))]
        if !query.name.isEmpty {
            items.append(URLQueryItem(name: "name", value: query.name))
        }
        return Endpoint(path: "character", queryItems: items)
    }
}
