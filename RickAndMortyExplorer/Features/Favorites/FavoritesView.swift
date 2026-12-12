import SwiftUI

struct FavoritesView: View {
    let viewModel: FavoritesViewModel

    var body: some View {
        content
            .navigationTitle("Favoritos")
            .task {
                await viewModel.onAppear()
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            LoadingStateView(message: "Carregando favoritos...")
        case .empty:
            ContentUnavailableView(
                "Nenhum favorito ainda",
                systemImage: "heart",
                description: Text("Toque no coração na tela de um personagem para salvá-lo aqui.")
            )
        case .error(let message):
            ErrorStateView(message: message) {
                Task { await viewModel.load() }
            }
        case .loaded:
            list
        }
    }

    private var list: some View {
        List {
            ForEach(viewModel.favorites) { character in
                Button {
                    viewModel.didSelect(character)
                } label: {
                    CharacterRowView(character: character, isFavorite: true)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Abre os detalhes do personagem")
                .accessibilityAction(named: "Remover dos favoritos") {
                    Task { await viewModel.remove(character) }
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        Task { await viewModel.remove(character) }
                    } label: {
                        Label("Remover", systemImage: "heart.slash")
                    }
                }
            }
        }
        .listStyle(.plain)
    }
}
