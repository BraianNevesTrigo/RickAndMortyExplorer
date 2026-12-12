import Foundation

/// Fonte de personagens da lista.
protocol CharacterRepository: Sendable {
    /// Retorna uma página de personagens.
    /// Uma busca sem resultados retorna uma página vazia, e não um erro.
    func fetchCharacters(query: CharacterQuery) async throws -> CharacterPage
}

/// Busca personagens na API e, para a lista sem filtros, mantém um cache local
/// usado como fallback quando não há conexão.
struct DefaultCharacterRepository: CharacterRepository {
    private let client: any HTTPClient
    private let cache: (any CharacterListCaching)?

    init(client: any HTTPClient, cache: (any CharacterListCaching)? = nil) {
        self.client = client
        self.cache = cache
    }

    func fetchCharacters(query: CharacterQuery) async throws -> CharacterPage {
        do {
            let page = try await fetchRemote(query)
            if query.isUnfiltered {
                await cache?.save(page, number: query.page)
            }
            return page
        } catch DomainError.noConnection where query.isUnfiltered {
            if let cached = await cache?.page(number: query.page) {
                return cached
            }
            throw DomainError.noConnection
        }
    }

    private func fetchRemote(_ query: CharacterQuery) async throws -> CharacterPage {
        do {
            let dto = try await client.get(CharacterEndpoints.list(query), as: CharacterPageDTO.self)
            return CharacterMapper.map(dto)
        } catch APIError.httpStatus(let code) where code == 404 {
            // A API responde 404 quando a busca não encontra nada.
            // Para o app isso é uma lista vazia, não um erro.
            return CharacterPage(characters: [], hasNextPage: false)
        } catch let error as APIError {
            throw error.domainError
        }
    }
}

private extension CharacterQuery {
    /// Só a lista "padrão" é cacheada: cachear cada busca não traria benefício real
    /// e mostraria resultados de outra busca quando offline.
    var isUnfiltered: Bool {
        name.isEmpty && status == nil
    }
}
