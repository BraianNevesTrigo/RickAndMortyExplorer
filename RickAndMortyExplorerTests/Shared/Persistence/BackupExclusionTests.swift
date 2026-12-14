import XCTest
@testable import RickAndMortyExplorer

/// Conteúdo que pode ser baixado de novo não deve entrar no backup do iCloud.
final class BackupExclusionTests: XCTestCase {
    private var directory: URL!

    override func setUp() {
        super.setUp()
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: directory)
        directory = nil
        super.tearDown()
    }

    func test_imageFileStore_excludesDirectoryFromBackup() throws {
        let store = ImageFileStore(directory: directory)

        try store.save(Data([0x01]), for: URL(string: "https://example.com/1.jpeg")!)

        XCTAssertTrue(try isExcludedFromBackup(directory))
    }

    func test_jsonFileStore_excludesFileWhenRequested() throws {
        let fileURL = directory.appendingPathComponent("cache.json")
        let store = JSONFileStore<[Int]>(fileURL: fileURL, excludedFromBackup: true)

        try store.save([1, 2, 3])

        XCTAssertTrue(try isExcludedFromBackup(fileURL))
    }

    func test_jsonFileStore_keepsUserDataInBackupByDefault() throws {
        let fileURL = directory.appendingPathComponent("favorites.json")
        let store = JSONFileStore<[Int]>(fileURL: fileURL)

        try store.save([1])

        XCTAssertFalse(try isExcludedFromBackup(fileURL))
    }

    private func isExcludedFromBackup(_ url: URL) throws -> Bool {
        try url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup ?? false
    }
}
