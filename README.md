# Rick & Morty Explorer

App iOS nativo que lista, detalha e favorita personagens da [Rick and Morty API](https://rickandmortyapi.com/documentation).

**Stack:** Swift · SwiftUI · MVVM-C · Clean Architecture · URLSession + async/await · XCTest. Sem dependências de terceiros.

---

## Sumário

- [Como rodar](#como-rodar)
- [Funcionalidades](#funcionalidades)
- [Arquitetura](#arquitetura)
- [Decisões e justificativas](#decisões-e-justificativas)
- [Concorrência](#concorrência)
- [Estados e tratamento de falhas](#estados-e-tratamento-de-falhas)
- [Testes](#testes)
- [Estrutura de pastas](#estrutura-de-pastas)
- [Suposições](#suposições)
- [Limitações e o que faria com mais tempo](#limitações-e-o-que-faria-com-mais-tempo)

---

## Como rodar

**Requisitos:** Xcode 16 ou superior, iOS 17+ (simulador ou aparelho).

```bash
git clone https://github.com/BraianNevesTrigo/RickAndMortyExplorer.git
cd RickAndMortyExplorer
open RickAndMortyExplorer.xcodeproj
```

- **Rodar o app:** selecione o scheme `RickAndMortyExplorer` e um simulador, depois `⌘R`.
- **Rodar os testes:** `⌘U`, ou pelo terminal:

```bash
xcodebuild test \
  -project RickAndMortyExplorer.xcodeproj \
  -scheme RickAndMortyExplorer \
  -destination 'platform=iOS Simulator,name=iPhone 16'
```

Não há passo de instalação de dependências. O projeto usa as pastas sincronizadas do Xcode 16, então arquivos novos dentro de `RickAndMortyExplorer/` e `RickAndMortyExplorerTests/` entram no target automaticamente.

---

## Funcionalidades

### Obrigatórias

| Requisito | Como foi feito |
|---|---|
| **Lista** com imagem e nome | `List` com avatar, nome, status e espécie |
| **Paginação** | Scroll infinito: ao exibir o último item, a próxima página é carregada. Falha na página seguinte mostra erro e "Tentar novamente" no rodapé, sem perder o que já foi carregado |
| **Busca por nome** | `.searchable` com debounce de 400 ms. Respostas de buscas antigas são descartadas |
| **Detalhe** | Status, espécie, tipo, gênero, origem, última localização e em quantos episódios o personagem aparece |
| **Favoritos persistentes** | Botão de coração no detalhe e aba "Favoritos". Os dados ficam salvos em disco e continuam lá depois de fechar o app |
| **Estados** | Carregando, vazio e erro (com retry) em todas as telas |

### Opcionais (também entregues)

- **Filtro por status:** menu na toolbar (Todos / Vivo / Morto / Desconhecido), combinável com a busca e mantido na paginação.
- **Offline:** a última lista carregada (sem filtros) fica em cache. Sem conexão, ela aparece com um banner avisando que os dados são do cache. A aba de favoritos funciona 100% offline. As imagens já vistas ficam salvas em disco, então aparecem nos dois casos.
- **Acessibilidade:** células lidas pelo VoiceOver como um único elemento ("Rick Sanchez, Vivo, Human, Favorito"), botão de favorito com rótulo que muda conforme o estado, títulos marcados como cabeçalho, `@ScaledMetric` e layout vertical da célula em tamanhos de fonte de acessibilidade, ação de acessibilidade para remover favorito sem precisar do swipe.

### Extras pequenos

Pull-to-refresh na lista, remoção de favorito por swipe, retry automático em rate limit (429) e imagens salvas em disco depois do primeiro download.

---

## Arquitetura

Clean Architecture com **MVVM-C** na apresentação. A regra de dependência aponta sempre para dentro: Presentation → Domain ← Data. No disco, o código é agrupado por feature (ver [Estrutura de pastas](#estrutura-de-pastas)); o diagrama abaixo mostra as camadas conceituais.

```
┌───────────────────────────────────────────────────────────────┐
│ App (composition root)                                        │
│   RickAndMortyExplorerApp · AppDependencies                   │
└───────────────────────────────┬───────────────────────────────┘
                                │ cria e injeta
┌───────────────────────────────▼───────────────────────────────┐
│ Presentation (SwiftUI + MVVM-C)                               │
│   AppCoordinator ─┬─ CharactersCoordinator : Lista → Detalhe  │
│                   └─ FavoritesCoordinator  : Favoritos → Detalhe
│   Views ──observam──▶ ViewModels ──avisam──▶ Coordinators     │
└───────────────────────────────┬───────────────────────────────┘
                                │ usa protocolos de casos de uso
┌───────────────────────────────▼───────────────────────────────┐
│ Domain (Swift puro, sem SwiftUI e sem URLSession)             │
│   Entidades · Casos de uso · Protocolos de repositório        │
└───────────────────────────────▲───────────────────────────────┘
                                │ implementa os protocolos
┌───────────────────────────────┴───────────────────────────────┐
│ Data                                                          │
│   URLSessionHTTPClient · Endpoints · DTOs · Mapper            │
│   DefaultCharacterRepository (API + cache offline)            │
│   LocalFavoritesRepository (arquivo JSON)                     │
└───────────────────────────────────────────────────────────────┘
```

### Como separei navegação, apresentação e dados

- **Navegação (Coordinators):** cada aba tem um coordinator dono da sua pilha (`path: [Route]`), ligada a uma `NavigationStack(path:)`. A View não conhece rotas nem outras telas. Quando o usuário toca num personagem, a View chama `viewModel.didSelect(_:)`, a ViewModel avisa o coordinator por um protocolo (`CharacterListNavigating`) e o coordinator decide o que empilhar. O `AppCoordinator` monta a `TabView` e é dono dos coordinators das abas.
- **Apresentação (ViewModels + Views):** ViewModels `@Observable` guardam o estado da tela e expõem métodos de intenção (`onAppear`, `retry`, `loadNextPage`, `selectStatus`…). Views só desenham o estado e encaminham eventos.
- **Dados (Repositories):** escondem de onde os dados vêm (API, cache, disco) e traduzem erros técnicos (`APIError`, `URLError`) para `DomainError`, o único tipo de erro que a apresentação conhece.

### Fluxo de uma busca

```
Usuário digita
  → CharacterListView (.searchable / onChange)
  → CharacterListViewModel.searchTextDidChange()     debounce de 400 ms
  → FetchCharactersUseCase.execute(query)            normaliza a query
  → DefaultCharacterRepository.fetchCharacters       API (ou cache se offline)
  → URLSessionHTTPClient.get                         async/await
  ← CharacterPage (domínio)
  ← ViewModel atualiza `state` e `characters` na main actor
  ← SwiftUI redesenha
```

---

## Decisões e justificativas

### Por que MVVM-C

É a preferência do time, e faz sentido para este app:

- **Testabilidade:** a navegação vira estado (`path`) e pode ser testada sem UI. Há testes que verificam que selecionar um personagem empilha `.characterDetail` no coordinator certo.
- **Reuso de fluxo:** o detalhe abre a partir de dois fluxos (lista e favoritos) sem que nenhuma das telas de origem saiba como ele é montado. A criação da ViewModel do detalhe fica numa fábrica compartilhada (`AppDependencies+CharacterDetail`).
- **Views simples:** sem `NavigationLink(destination:)` espalhado, as Views não dependem umas das outras.

**No SwiftUI**, o coordinator é um objeto `@Observable` que expõe `path` para a `NavigationStack` e um `destination(for:)` que monta a tela de cada rota. Assim a navegação continua declarativa e o estado de navegação fica fora das Views.

### Por que Clean Architecture

O domínio não importa SwiftUI nem faz rede, então as regras ficam isoladas e fáceis de testar. Trocar a fonte de dados (outro backend, SwiftData, GraphQL) não afeta apresentação nem domínio.

**Sobre o tamanho:** para um app deste porte, Clean tem algum custo (mais tipos e protocolos). Mantive os casos de uso finos e criei protocolos só onde eles servem para injeção ou mock. Não criei caso de uso de detalhe, por exemplo: a lista já traz o personagem completo, então o detalhe recebe a entidade pela rota e abre sem nova requisição.

### SwiftUI + Observation (`@Observable`)

- `@Observable` (iOS 17) atualiza só as Views que leem a propriedade alterada, tem menos boilerplate que `ObservableObject`/`@Published` e permite `@Bindable` para bindings como o da busca.
- iOS 17 como versão mínima também libera `ContentUnavailableView` (estados de vazio e erro nativos), `onChange` com dois parâmetros e `.topBarTrailing`.

### URLSession com async/await

O cliente (`URLSessionHTTPClient`) é uma `struct` sem estado mutável, portanto `Sendable`. Usa `URLSession.data(for:)` e um `Endpoint` que monta a `URLRequest`. Erros são classificados em `APIError` (sem conexão, status HTTP, decodificação…) e o cancelamento (`URLError.cancelled`) é propagado como `CancellationError`, que a apresentação ignora em vez de mostrar como erro.

A sessão usa **timeout de 15s** (o padrão é 60s). Numa rede ruim, o timeout vira `.noConnection` e a lista cai no cache offline, em vez de deixar o usuário um minuto esperando.

O caso **404 em busca sem resultado** é tratado no repositório: a API responde 404 quando nada é encontrado, mas para o app isso é uma lista vazia, não uma falha.

### Persistência: arquivo JSON em vez de SwiftData/Core Data

Favoritos e cache são poucos registros, sem consultas nem relacionamentos. Um arquivo JSON em Application Support, gravado com escrita atômica, resolve com muito menos complexidade e é trivial de testar (cada teste usa um diretório temporário). O acesso fica dentro de `actor`s (`LocalFavoritesRepository`, `FileCharacterListCache`), o que serializa leituras e escritas.

O que pode ser baixado de novo (cache da lista e imagens) é marcado com `isExcludedFromBackup`, seguindo as regras de armazenamento da Apple; os favoritos, que são dados do usuário, continuam no backup do iCloud.

Os dados salvos usam um tipo próprio (`CharacterRecord`), separado da entidade de domínio, para que mudanças na entidade não quebrem o que já está no disco.

Se o app crescesse (episódios, locais, buscas locais), migraria para SwiftData. Como está atrás do protocolo `FavoritesRepository`, a troca não afeta nenhuma outra camada.

### Sem bibliotecas de terceiros

URLSession, Observation e XCTest atendem tudo o que o desafio pede. Isso evita dependência de manutenção externa e mostra o uso da plataforma. Num projeto de produção com muitas telas de imagem, eu avaliaria Nuke ou Kingfisher, que já trazem prefetch e mais opções de cache.

### Rate limit (429) e carregamento de imagens

Durante os testes, a rolagem da lista passou a receber **429 Too Many Requests** a cada duas páginas. A causa: os avatares são servidos pelo mesmo host da API. Com `AsyncImage`, cada página disparava uns 20 downloads ao mesmo tempo, e as imagens eram baixadas de novo quando a célula voltava para a tela. Isso consumia o limite de requisições por IP, e a próxima página era recusada.

A correção atacou as duas pontas:

- **Tratar o 429:** `RetryingHTTPClient` é um decorator do `HTTPClient` que repete a requisição até 3 vezes. Ele respeita o header `Retry-After` ou, sem ele, usa backoff exponencial (1s, 2s, 4s, até 10s). Só o 429 é repetido. Se as tentativas acabarem, a tela mostra uma mensagem específica (`DomainError.rateLimited`).
- **Gerar menos requisições:** `ImageLoader` (um `actor`) substituiu o `AsyncImage`, com uma regra só: **toda imagem baixada é salva em disco e nunca mais é pedida à API**, com ou sem internet. A ordem de busca é memória (`NSCache`) → disco → rede.
  - **Disco:** `ImageFileStore`, um arquivo por imagem em Application Support, com a URL da imagem como chave. O conjunto de avatares é finito (uns 826, cerca de 20 MB no máximo), então não precisa de limpeza. A pasta fica fora do backup do iCloud, porque as imagens podem ser baixadas de novo. O mesmo armazenamento atende a lista, o detalhe e os favoritos, inclusive offline.
  - **Limite de downloads simultâneos:** feito pela própria `URLSession` (`httpMaximumConnectionsPerHost = 3`). Downloads de células que saem da tela são cancelados junto com a `.task` da célula.
  - **Retry em 429:** usa a mesma `RetryPolicy` das requisições da API.
  - **Sem o timeout de 15s da API:** o relógio do timeout corre enquanto a requisição espera na fila das 3 conexões. Com a lista cheia, as últimas imagens falhavam só por esperar a vez, então a sessão das imagens usa o padrão de 60s.
  - **Nova tentativa na célula:** se o download falhar, a célula tenta de novo depois de 2s e de 5s enquanto estiver visível, antes de mostrar o ícone de erro.

Uma primeira versão tinha mais peças: semáforo próprio, dois caches em disco (`URLCache` e outro só para favoritos) e uma pausa global depois de um 429. Ela foi simplificada para a regra acima, que é mais fácil de entender, cobre o offline completo e reduz ainda mais as requisições. A nova tentativa na célula chegou a sair nessa simplificação e voltou depois, quando ficou claro que uma falha passageira deixava a imagem presa no erro.

### Prefixo `RMCharacter`

A entidade se chama `RMCharacter` para não conflitar com `Swift.Character`.

---

## Concorrência

- **ViewModels e Coordinators são `@MainActor`.** Todo estado lido pela UI muda na main thread, sem `DispatchQueue.main.async` manual.
- **I/O fora da main thread.** Os casos de uso e repositórios são `async` e não são isolados à main actor. `URLSession.data(for:)` e os `actor`s de persistência executam fora dela. Ao terminar o `await`, a ViewModel volta automaticamente para a main actor.
- **Respostas fora de ordem.** A lista usa um contador de geração (`generation`). Cada nova busca, filtro ou refresh incrementa o contador, e respostas de requisições anteriores são descartadas. Assim, um resultado atrasado da busca "ri" nunca sobrescreve o resultado de "rick".
- **Debounce com cancelamento.** Cada tecla cancela a `Task` de busca pendente. Só a última, depois de 400 ms sem digitação, chega à rede.
- **Proteções simples:** a paginação não dispara duas vezes (`isLoadingNextPage`), o botão de favorito fica desabilitado durante a gravação e a ViewModel ignora IDs repetidos ao juntar páginas.
- **Persistência em `actor`s:** dois toques rápidos no favorito nunca gravam o arquivo ao mesmo tempo.
- **Imagens:** o `ImageLoader` é um `actor`, e a leitura e gravação em disco acontecem fora da main thread, assim como a decodificação (`byPreparingForDisplay`). A carga de cada avatar roda em `.task(id:)`: quando a célula sai da tela, a task é cancelada e o download também.

---

## Estados e tratamento de falhas

| Tela | Carregando | Vazio | Erro |
|---|---|---|---|
| Lista | Tela de loading (pull-to-refresh mantém a lista visível e, se falhar, mostra um aviso no topo sem apagar a lista) | Mensagem diferente para busca, filtro ou lista vazia | Tela de erro com "Tentar novamente" |
| Paginação | Spinner no rodapé | — | Mensagem e retry no rodapé, sem perder a lista |
| Detalhe | — (abre com os dados da rota) | — | Alerta se não conseguir salvar o favorito |
| Favoritos | Loading só na primeira carga | Orientação de como favoritar | Tela de erro com retry |

As mensagens vêm de `DomainError` (sem conexão, servidor instável, rate limit, resposta inesperada, não encontrado) e são traduzidas em um único lugar (`ErrorMessage`).

---

## Testes

**80 testes unitários** com XCTest, organizados por camada:

| Camada | O que cobre |
|---|---|
| **Domain** | Normalização da query (trim e página mínima), toggle de favorito, ordem dos favoritos |
| **Data** | `URLSessionHTTPClient` com `URLProtocolStub` (URL e query montadas, decodificação, status HTTP, sem conexão, JSON inválido); mapeamento a partir de JSON real da API; 404 vira página vazia; tradução de erros (incluindo 429 e `Retry-After`); retry com backoff (`RetryingHTTPClient`); endpoints com filtros; persistência de favoritos entre instâncias; cache offline (o que é e o que não é cacheado, fallback, reset na página 1); `ImageLoader` (um download por imagem, imagem salva em disco usada sem rede numa nova sessão, arquivo corrompido baixado de novo, dado inválido, retry e `Retry-After` em 429) |
| **Presentation** | ViewModels da lista (estados, paginação, duplicados, erro no rodapé, busca com debounce e cancelamento, filtro, offline), do detalhe e de favoritos; navegação dos coordinators |

**Abordagem:** mocks e spies escritos à mão (sem framework), injetados pelos protocolos. Para favoritos, uso uma implementação em memória que se comporta como a real, em vez de mocks com expectativas, o que deixa os testes menos acoplados à implementação. O debounce é injetado (`.zero` nos testes), então os testes não dependem de tempo real.

Não incluí testes de UI nem de snapshot (ver a última seção).

---

## Estrutura de pastas

O código é organizado **por feature**. Cada feature reúne na mesma pasta tudo o que é dela: View, ViewModel, Coordinator, casos de uso e repositório. O que é usado por mais de uma feature fica em `Shared/`.

Convenções:

- **Protocolo e implementação no mesmo arquivo**, com o protocolo acima da `struct`/`class`/`actor` que o implementa (ex.: `FetchCharactersUseCase` + `DefaultFetchCharactersUseCase`).
- **Protocolo ou repositório usado por mais de uma feature vai para `Shared/`.** É o caso de `FavoritesRepository`, usado pela lista (marca os favoritos), pelo detalhe (botão de favoritar) e pela aba de favoritos.

```
RickAndMortyExplorer/
├── App/                          # Entry point, composition root e AppCoordinator (TabView)
├── Features/
│   ├── CharacterList/
│   │   ├── CharacterListView.swift
│   │   ├── CharacterListViewModel.swift      # + protocolo CharacterListNavigating
│   │   ├── CharactersCoordinator.swift
│   │   ├── FetchCharactersUseCase.swift
│   │   ├── CharacterRepository.swift         # protocolo + DefaultCharacterRepository
│   │   ├── CharacterEndpoints.swift
│   │   └── CharacterListCache.swift          # cache offline da lista
│   ├── CharacterDetail/
│   │   ├── CharacterDetailView.swift
│   │   ├── CharacterDetailViewModel.swift
│   │   └── AppDependencies+CharacterDetail.swift  # fábrica usada pelos dois fluxos
│   └── Favorites/
│       ├── FavoritesView.swift
│       ├── FavoritesViewModel.swift          # + protocolo FavoritesNavigating
│       ├── FavoritesCoordinator.swift
│       └── GetFavoritesUseCase.swift
├── Shared/
│   ├── Domain/                   # Entidades (RMCharacter, CharacterQuery…) e DomainError
│   ├── Favorites/                # FavoritesRepository + LocalFavoritesRepository,
│   │                             # ToggleFavoriteUseCase, GetFavoriteIDsUseCase
│   ├── Network/                  # HTTPClient, RetryingHTTPClient, Endpoint, APIError
│   ├── Data/                     # DTOs, mapper e formato persistido (CharacterRecord)
│   ├── Persistence/              # JSONFileStore
│   ├── Navigation/               # Protocolo base Coordinator
│   └── UI/                       # Componentes, ImageLoader + ImageFileStore, formatação e mensagens de erro
└── Resources/

RickAndMortyExplorerTests/        # Espelha a estrutura do app
├── Features/ · Shared/
├── Mocks/                        # Stubs, spies e repositório em memória
├── Fixtures/                     # JSON da API e entidades de exemplo
└── Helpers/
```

**Organização por feature vs. camadas de Clean Architecture:** as camadas continuam existindo, mas como papel de cada tipo, e não como pasta. A regra de dependência é a mesma: View → ViewModel → UseCase → protocolo do Repository ← implementação. As implementações ficam sempre atrás de protocolos, e o domínio (`Shared/Domain`, casos de uso) não importa SwiftUI. Agrupar por feature deixa tudo o que muda junto no mesmo lugar e facilita extrair cada feature para um módulo (Swift Package) no futuro.

---

## Suposições

- **Favoritos guardam um "retrato" do personagem** (dados e imagem) no momento em que foram salvos. Eles não são atualizados se a API mudar, o que é aceitável para dados de uma série e permite usar a aba offline.
- **O cache offline cobre só a lista sem busca e sem filtro.** Cachear cada busca ocuparia espaço sem benefício real e poderia mostrar resultados de outra busca quando offline.
- **Ordem dos favoritos:** do mais recente para o mais antigo.
- **Textos em português**, já que o público do desafio é brasileiro. Ficaram como literais no código (ver limitações).

---

## Limitações e o que faria com mais tempo

- **Localização:** mover os textos para um String Catalog (`Localizable.xcstrings`) e adicionar inglês.
- **Testes de UI e snapshot:** XCUITest para o fluxo principal (buscar → abrir detalhe → favoritar → ver na aba) e snapshots dos estados de cada tela, incluindo fontes de acessibilidade e modo escuro.
- **Sincronização reativa de favoritos:** hoje a lista e a aba de favoritos recarregam ao reaparecer. Um stream de mudanças (`AsyncStream`) no repositório atualizaria todas as telas na hora, sem depender do ciclo de vida da View.
- **Imagens:** prefetch das próximas células, miniaturas redimensionadas para o tamanho da célula (hoje a imagem inteira, de 300×300, fica em memória) e, se a API passasse a ter imagens que mudam, uma política de expiração do cache em disco.
- **Episódios no detalhe:** hoje o detalhe mostra em quantos episódios o personagem aparece. A API devolve a lista de episódios (URLs), e daria para buscar todos numa requisição só (`/episode/1,2,3`) e mostrar código e nome ("S01E01 · Pilot"). Para isso, a entidade guardaria os IDs dos episódios em vez da contagem (aceitando os favoritos já salvos no formato antigo), e a feature de detalhe ganharia repositório e caso de uso próprios, além de estados de carregando, erro e offline para essa seção. Ficou de fora porque não é pedido e adicionaria uma requisição e bastante código a uma tela que hoje abre instantaneamente.
- **Deep link:** abrir o detalhe a partir do ID do personagem.
- **Modularização:** cada feature e o `Shared/` como Swift Packages locais, para o compilador garantir as dependências entre elas.
- **Swift 6 / strict concurrency completa:** o código já usa `Sendable`, `actor`s e `@MainActor`. O próximo passo seria ativar o modo Swift 6 e resolver os avisos restantes.
- **Observabilidade:** logs estruturados com `os.Logger` nas falhas de rede e persistência.

---

## Histórico de commits

Os commits seguem o padrão [Conventional Commits](https://www.conventionalcommits.org/) e acompanham a construção de dentro para fora: setup → domínio → dados → apresentação → testes → opcionais → documentação. Use `git log --oneline` para ver a evolução.
