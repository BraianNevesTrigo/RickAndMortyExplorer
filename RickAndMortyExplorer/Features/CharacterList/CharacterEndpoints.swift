import Foundation

enum CharacterEndpoints {
    static func list(_ query: CharacterQuery) -> Endpoint {
        var items = [URLQueryItem(name: "page", value: String(query.page))]
        if !query.name.isEmpty {
            items.append(URLQueryItem(name: "name", value: query.name))
        }
        if let status = query.status {
            items.append(URLQueryItem(name: "status", value: CharacterMapper.apiValue(for: status)))
        }
        return Endpoint(path: "character", queryItems: items)
    }
}
