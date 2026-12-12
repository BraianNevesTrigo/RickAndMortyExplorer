import Foundation

/// Espelho do JSON de `/character`. Usado apenas na camada de dados.
struct CharacterPageDTO: Decodable {
    let info: PageInfoDTO
    let results: [CharacterDTO]
}

struct PageInfoDTO: Decodable {
    let count: Int
    let pages: Int
    let next: String?
    let prev: String?
}

struct CharacterDTO: Decodable {
    let id: Int
    let name: String
    let status: String
    let species: String
    let type: String
    let gender: String
    let origin: LocationReferenceDTO
    let location: LocationReferenceDTO
    let image: String
    let episode: [String]
}

struct LocationReferenceDTO: Decodable {
    let name: String
    let url: String
}
