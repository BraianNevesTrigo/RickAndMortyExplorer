import Foundation
@testable import RickAndMortyExplorer

actor CharacterListCacheSpy: CharacterListCaching {
    private(set) var savedPages: [Int: CharacterPage] = [:]

    func save(_ page: CharacterPage, number: Int) async {
        savedPages[number] = page
    }

    func page(number: Int) async -> CharacterPage? {
        guard let page = savedPages[number] else { return nil }
        return CharacterPage(characters: page.characters, hasNextPage: page.hasNextPage, isFromCache: true)
    }
}
