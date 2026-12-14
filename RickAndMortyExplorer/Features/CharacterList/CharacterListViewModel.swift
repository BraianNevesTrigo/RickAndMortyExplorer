import Foundation
import Observation

@MainActor
protocol CharacterListNavigating: AnyObject {
    func showDetail(for character: RMCharacter)
}

/// Estado e regras da lista: carregamento inicial, paginação infinita e busca com debounce.
///
/// Roda na main actor porque todo o estado é lido pela UI. As chamadas aos casos de uso
/// são `async` e executam fora da main thread; ao voltar, as atualizações de estado
/// acontecem automaticamente na main actor.
@MainActor
@Observable
final class CharacterListViewModel {
    enum State: Equatable {
        case idle
        case loading
        case loaded
        case empty
        case error(String)
    }

    private(set) var state: State = .idle
    private(set) var characters: [RMCharacter] = []
    private(set) var favoriteIDs: Set<Int> = []
    private(set) var isLoadingNextPage = false
    private(set) var nextPageErrorMessage: String?
    private(set) var hasNextPage = false
    private(set) var selectedStatus: CharacterStatus?
    /// Indica que a lista exibida veio do cache por falta de conexão.
    private(set) var isShowingCachedData = false
    /// Erro de um pull-to-refresh que falhou com a lista já na tela.
    /// A lista é mantida e o erro aparece num aviso, em vez de substituir tudo pela tela de erro.
    private(set) var refreshErrorMessage: String?
    var searchText = ""

    @ObservationIgnored weak var navigator: CharacterListNavigating?
    @ObservationIgnored private(set) var searchTask: Task<Void, Never>?
    @ObservationIgnored private var currentPage = 1
    /// Incrementado a cada nova busca. Respostas de buscas antigas são descartadas,
    /// evitando que um resultado atrasado sobrescreva o atual.
    @ObservationIgnored private var generation = 0

    private let fetchCharacters: FetchCharactersUseCase
    private let getFavoriteIDs: GetFavoriteIDsUseCase
    private let searchDebounce: Duration

    init(
        fetchCharacters: FetchCharactersUseCase,
        getFavoriteIDs: GetFavoriteIDsUseCase,
        searchDebounce: Duration = .milliseconds(400)
    ) {
        self.fetchCharacters = fetchCharacters
        self.getFavoriteIDs = getFavoriteIDs
        self.searchDebounce = searchDebounce
    }

    // MARK: - Eventos da View

    func onAppear() async {
        await refreshFavorites()
        if state == .idle {
            await loadFirstPage()
        }
    }

    func searchTextDidChange() {
        searchTask?.cancel()
        let debounce = searchDebounce
        searchTask = Task { [weak self] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            await self?.loadFirstPage()
        }
    }

    /// Indica se o rodapé de "carregando mais" deve aparecer.
    /// Fica visível enquanto houver próxima página, e não só durante a requisição,
    /// para o usuário nunca chegar ao fim da lista achando que acabou.
    var showsPaginationFooter: Bool {
        state == .loaded && hasNextPage && nextPageErrorMessage == nil
    }

    /// Pede a próxima página um pouco antes do fim (últimos `prefetchDistance` itens),
    /// para a lista quase nunca chegar a mostrar o rodapé carregando.
    func onItemAppear(_ character: RMCharacter) {
        let prefetchDistance = 5
        guard characters.suffix(prefetchDistance).contains(where: { $0.id == character.id }) else { return }
        Task { await loadNextPage() }
    }

    /// Chamado quando o rodapé aparece na tela.
    func onPaginationFooterAppear() {
        Task { await loadNextPage() }
    }

    func selectStatus(_ status: CharacterStatus?) async {
        guard status != selectedStatus else { return }
        selectedStatus = status
        searchTask?.cancel()
        await loadFirstPage()
    }

    func retry() async {
        await loadFirstPage()
    }

    func refresh() async {
        await loadFirstPage(showsLoading: false)
    }

    func didSelect(_ character: RMCharacter) {
        navigator?.showDetail(for: character)
    }

    func isFavorite(_ character: RMCharacter) -> Bool {
        favoriteIDs.contains(character.id)
    }

    // MARK: - Carregamento

    func loadFirstPage(showsLoading: Bool = true) async {
        generation += 1
        let requestGeneration = generation
        if showsLoading || characters.isEmpty {
            state = .loading
        }
        isLoadingNextPage = false
        nextPageErrorMessage = nil
        refreshErrorMessage = nil

        do {
            let page = try await fetchCharacters.execute(CharacterQuery(name: searchText, status: selectedStatus, page: 1))
            guard requestGeneration == generation else { return }
            currentPage = 1
            hasNextPage = page.hasNextPage
            characters = page.characters
            isShowingCachedData = page.isFromCache
            state = characters.isEmpty ? .empty : .loaded
        } catch {
            guard requestGeneration == generation, !(error is CancellationError) else { return }
            if !showsLoading, state == .loaded, !characters.isEmpty {
                refreshErrorMessage = ErrorMessage.text(for: error)
                return
            }
            characters = []
            isShowingCachedData = false
            state = .error(ErrorMessage.text(for: error))
        }
    }

    func loadNextPage() async {
        guard state == .loaded, hasNextPage, !isLoadingNextPage else { return }
        let requestGeneration = generation
        isLoadingNextPage = true
        nextPageErrorMessage = nil

        do {
            let page = try await fetchCharacters.execute(CharacterQuery(name: searchText, status: selectedStatus, page: currentPage + 1))
            guard requestGeneration == generation else { return }
            currentPage += 1
            hasNextPage = page.hasNextPage
            let existingIDs = Set(characters.map(\.id))
            characters += page.characters.filter { !existingIDs.contains($0.id) }
            isLoadingNextPage = false
        } catch {
            guard requestGeneration == generation else { return }
            isLoadingNextPage = false
            if !(error is CancellationError) {
                nextPageErrorMessage = ErrorMessage.text(for: error)
            }
        }
    }

    private func refreshFavorites() async {
        // Falha ao ler favoritos não deve impedir a lista de aparecer.
        favoriteIDs = (try? await getFavoriteIDs.execute()) ?? favoriteIDs
    }
}
