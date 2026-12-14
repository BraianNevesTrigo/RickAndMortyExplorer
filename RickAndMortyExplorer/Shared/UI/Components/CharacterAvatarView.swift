import SwiftUI

/// Imagem do personagem com placeholder, carregada pelo `ImageLoader`.
struct CharacterAvatarView: View {
    private enum Phase {
        case loading
        case loaded(UIImage)
        case failed
    }

    let url: URL?
    private let loader: ImageLoader
    @State private var phase: Phase

    init(url: URL?, loader: ImageLoader = .shared) {
        self.url = url
        self.loader = loader
        // Se a imagem já está em memória, aparece direto, sem piscar o placeholder.
        let cached = url.flatMap { loader.cachedImage(for: $0) }
        _phase = State(initialValue: cached.map { Phase.loaded($0) } ?? .loading)
    }

    var body: some View {
        content
            // Cancelada automaticamente quando a célula sai da tela.
            .task(id: url) {
                await load()
            }
    }

    @ViewBuilder
    private var content: some View {
        switch phase {
        case .loaded(let image):
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        case .failed:
            placeholder(systemImage: "person.crop.circle.badge.exclamationmark")
        case .loading:
            placeholder(systemImage: "person.crop.circle")
                .overlay { ProgressView() }
        }
    }

    private func load() async {
        guard let url else {
            phase = .failed
            return
        }
        if let cached = loader.cachedImage(for: url) {
            phase = .loaded(cached)
            return
        }
        phase = .loading
        do {
            let image = try await loader.image(for: url)
            phase = .loaded(image)
        } catch {
            // Célula saiu da tela: não é falha, a carga recomeça quando ela voltar.
            if !Task.isCancelled {
                phase = .failed
            }
        }
    }

    private func placeholder(systemImage: String) -> some View {
        ZStack {
            Color(.secondarySystemBackground)
            Image(systemName: systemImage)
                .font(.title)
                .foregroundStyle(.secondary)
        }
    }
}
