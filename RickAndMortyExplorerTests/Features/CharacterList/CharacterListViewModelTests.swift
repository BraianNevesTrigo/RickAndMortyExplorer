import XCTest
@testable import RickAndMortyExplorer

@MainActor
final class CharacterListViewModelTests: XCTestCase {
    private var fetchCharacters: FetchCharactersUseCaseMock!
    private var favoritesRepository: InMemoryFavoritesRepository!
    private var sut: CharacterListViewModel!

    override func setUp() async throws {
        try await super.setUp()
        fetchCharacters = FetchCharactersUseCaseMock()
        favoritesRepository = InMemoryFavoritesRepository()
        sut = CharacterListViewModel(
            fetchCharacters: fetchCharacters,
            getFavoriteIDs: DefaultGetFavoriteIDsUseCase(repository: favoritesRepository),
            searchDebounce: .zero
        )
    }

    override func tearDown() async throws {
        sut = nil
        fetchCharacters = nil
        favoritesRepository = nil
        try await super.tearDown()
    }

    // MARK: - Carregamento inicial

    func test_initialState_isIdle() {
        XCTAssertEqual(sut.state, .idle)
        XCTAssertTrue(sut.characters.isEmpty)
    }

    func test_onAppear_loadsFirstPage() async {
        fetchCharacters.results = [.success(.fixture(ids: 1...20, hasNextPage: true))]

        await sut.onAppear()

        XCTAssertEqual(sut.state, .loaded)
        XCTAssertEqual(sut.characters.count, 20)
        XCTAssertEqual(fetchCharacters.receivedQueries, [CharacterQuery(name: "", page: 1)])
    }

    func test_onAppear_showsEmptyStateWhenThereAreNoCharacters() async {
        fetchCharacters.results = [.success(CharacterPage(characters: [], hasNextPage: false))]

        await sut.onAppear()

        XCTAssertEqual(sut.state, .empty)
    }

    func test_onAppear_showsErrorStateOnFailure() async {
        fetchCharacters.results = [.failure(DomainError.noConnection)]

        await sut.onAppear()

        XCTAssertEqual(sut.state, .error(ErrorMessage.text(for: DomainError.noConnection)))
    }

    func test_onAppear_doesNotReloadWhenAlreadyLoaded() async {
        fetchCharacters.results = [.success(.fixture(ids: 1...5))]

        await sut.onAppear()
        await sut.onAppear()

        XCTAssertEqual(fetchCharacters.receivedQueries.count, 1)
    }

    func test_onAppear_marksFavoriteCharacters() async throws {
        try await favoritesRepository.add(.fixture(id: 2))
        fetchCharacters.results = [.success(.fixture(ids: 1...3))]

        await sut.onAppear()

        XCTAssertFalse(sut.isFavorite(.fixture(id: 1)))
        XCTAssertTrue(sut.isFavorite(.fixture(id: 2)))
    }

    func test_retry_afterError_loadsCharacters() async {
        fetchCharacters.results = [
            .failure(DomainError.server),
            .success(.fixture(ids: 1...3))
        ]

        await sut.onAppear()
        await sut.retry()

        XCTAssertEqual(sut.state, .loaded)
        XCTAssertEqual(sut.characters.count, 3)
    }

    func test_refresh_onFailure_keepsListAndShowsBanner() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .failure(DomainError.server)
        ]
        await sut.onAppear()

        await sut.refresh()

        XCTAssertEqual(sut.state, .loaded)
        XCTAssertEqual(sut.characters.count, 20)
        XCTAssertEqual(sut.refreshErrorMessage, ErrorMessage.text(for: DomainError.server))
    }

    func test_refresh_afterFailure_clearsBannerOnSuccess() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20)),
            .failure(DomainError.server),
            .success(.fixture(ids: 1...20))
        ]
        await sut.onAppear()
        await sut.refresh()

        await sut.refresh()

        XCTAssertNil(sut.refreshErrorMessage)
    }

    // MARK: - Paginação

    func test_loadNextPage_appendsNextPage() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .success(.fixture(ids: 21...40, hasNextPage: false))
        ]

        await sut.onAppear()
        await sut.loadNextPage()

        XCTAssertEqual(sut.characters.map(\.id), Array(1...40))
        XCTAssertEqual(fetchCharacters.receivedQueries.last?.page, 2)
        XCTAssertFalse(sut.isLoadingNextPage)
    }

    func test_loadNextPage_doesNothingWhenThereIsNoNextPage() async {
        fetchCharacters.results = [.success(.fixture(ids: 1...5, hasNextPage: false))]

        await sut.onAppear()
        await sut.loadNextPage()

        XCTAssertEqual(fetchCharacters.receivedQueries.count, 1)
    }

    func test_loadNextPage_ignoresDuplicatedCharacters() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...3, hasNextPage: true)),
            .success(.fixture(ids: 3...5, hasNextPage: false))
        ]

        await sut.onAppear()
        await sut.loadNextPage()

        XCTAssertEqual(sut.characters.map(\.id), [1, 2, 3, 4, 5])
    }

    func test_loadNextPage_onFailure_keepsListAndShowsFooterError() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .failure(DomainError.noConnection)
        ]

        await sut.onAppear()
        await sut.loadNextPage()

        XCTAssertEqual(sut.state, .loaded)
        XCTAssertEqual(sut.characters.count, 20)
        XCTAssertNotNil(sut.nextPageErrorMessage)
    }

    func test_showsPaginationFooter_whileThereIsANextPage() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .success(.fixture(ids: 21...40, hasNextPage: false))
        ]

        await sut.onAppear()
        XCTAssertTrue(sut.showsPaginationFooter)

        await sut.loadNextPage()
        XCTAssertFalse(sut.showsPaginationFooter)
    }

    func test_showsPaginationFooter_isHiddenWhenNextPageFails() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .failure(DomainError.noConnection)
        ]

        await sut.onAppear()
        await sut.loadNextPage()

        XCTAssertFalse(sut.showsPaginationFooter)
        XCTAssertNotNil(sut.nextPageErrorMessage)
    }

    // MARK: - Busca

    func test_search_reloadsFirstPageWithName() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .success(.fixture(ids: 1...2))
        ]
        await sut.onAppear()

        sut.searchText = "rick"
        sut.searchTextDidChange()
        await sut.searchTask?.value

        XCTAssertEqual(fetchCharacters.receivedQueries.last, CharacterQuery(name: "rick", page: 1))
        XCTAssertEqual(sut.characters.count, 2)
    }

    func test_search_cancelsPreviousPendingSearch() async {
        let slowSUT = CharacterListViewModel(
            fetchCharacters: fetchCharacters,
            getFavoriteIDs: DefaultGetFavoriteIDsUseCase(repository: favoritesRepository),
            searchDebounce: .milliseconds(200)
        )

        slowSUT.searchText = "ri"
        slowSUT.searchTextDidChange()
        slowSUT.searchText = "rick"
        slowSUT.searchTextDidChange()
        await slowSUT.searchTask?.value

        XCTAssertEqual(fetchCharacters.receivedQueries, [CharacterQuery(name: "rick", page: 1)])
    }

    // MARK: - Filtro por status

    func test_selectStatus_reloadsFirstPageWithStatus() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .success(.fixture(ids: 1...5))
        ]
        await sut.onAppear()

        await sut.selectStatus(.alive)

        XCTAssertEqual(sut.selectedStatus, .alive)
        XCTAssertEqual(fetchCharacters.receivedQueries.last, CharacterQuery(name: "", status: .alive, page: 1))
        XCTAssertEqual(sut.characters.count, 5)
    }

    func test_selectStatus_keepsFilterWhenPaginating() async {
        fetchCharacters.results = [
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .success(.fixture(ids: 1...20, hasNextPage: true)),
            .success(.fixture(ids: 21...30))
        ]
        await sut.onAppear()
        await sut.selectStatus(.dead)

        await sut.loadNextPage()

        XCTAssertEqual(fetchCharacters.receivedQueries.last, CharacterQuery(name: "", status: .dead, page: 2))
    }

    func test_selectStatus_sameStatus_doesNotReload() async {
        fetchCharacters.results = [.success(.fixture(ids: 1...5))]
        await sut.onAppear()

        await sut.selectStatus(nil)

        XCTAssertEqual(fetchCharacters.receivedQueries.count, 1)
    }

    // MARK: - Offline

    func test_onAppear_withCachedPage_flagsCachedData() async {
        fetchCharacters.results = [.success(CharacterPage(characters: [.fixture(id: 1)], hasNextPage: false, isFromCache: true))]

        await sut.onAppear()

        XCTAssertEqual(sut.state, .loaded)
        XCTAssertTrue(sut.isShowingCachedData)
    }

    func test_refresh_backOnline_clearsCachedFlag() async {
        fetchCharacters.results = [
            .success(CharacterPage(characters: [.fixture(id: 1)], hasNextPage: false, isFromCache: true)),
            .success(.fixture(ids: 1...3))
        ]
        await sut.onAppear()

        await sut.refresh()

        XCTAssertFalse(sut.isShowingCachedData)
    }

    // MARK: - Navegação

    func test_didSelect_asksNavigatorToShowDetail() {
        let navigator = NavigatorSpy()
        sut.navigator = navigator

        sut.didSelect(.fixture(id: 7))

        XCTAssertEqual(navigator.shownCharacters.map(\.id), [7])
    }
}
