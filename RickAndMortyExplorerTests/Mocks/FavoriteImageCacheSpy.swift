import Foundation
@testable import RickAndMortyExplorer

actor FavoriteImageCacheSpy: FavoriteImageCaching {
    private(set) var pinnedURLs: [URL] = []
    private(set) var unpinnedURLs: [URL] = []

    func pinImage(at url: URL) async {
        pinnedURLs.append(url)
    }

    func unpinImage(at url: URL) async {
        unpinnedURLs.append(url)
    }
}
