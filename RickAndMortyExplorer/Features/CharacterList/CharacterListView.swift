import SwiftUI

struct CharacterListView: View {
    @Bindable var viewModel: CharacterListViewModel

    var body: some View {
        content
            .navigationTitle("Personagens")
            .searchable(text: $viewModel.searchText, prompt: "Buscar por nome")
            .autocorrectionDisabled()
            .onChange(of: viewModel.searchText) { _, _ in
                viewModel.searchTextDidChange()
            }
            .task {
                await viewModel.onAppear()
            }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            LoadingStateView(message: "Carregando personagens...")
        case .empty:
            emptyView
        case .error(let message):
            ErrorStateView(message: message) {
                Task { await viewModel.retry() }
            }
        case .loaded:
            list
        }
    }

    @ViewBuilder
    private var emptyView: some View {
        if viewModel.searchText.trimmingCharacters(in: .whitespaces).isEmpty {
            ContentUnavailableView(
                "Nenhum personagem",
                systemImage: "person.3",
                description: Text("Não há personagens para mostrar.")
            )
        } else {
            ContentUnavailableView.search(text: viewModel.searchText)
        }
    }

    private var list: some View {
        List {
            ForEach(viewModel.characters) { character in
                Button {
                    viewModel.didSelect(character)
                } label: {
                    CharacterRowView(character: character, isFavorite: viewModel.isFavorite(character))
                }
                .buttonStyle(.plain)
                .onAppear {
                    viewModel.onItemAppear(character)
                }
            }

            paginationFooter
        }
        .listStyle(.plain)
        .refreshable {
            await viewModel.refresh()
        }
    }

    @ViewBuilder
    private var paginationFooter: some View {
        if viewModel.isLoadingNextPage {
            ProgressView()
                .frame(maxWidth: .infinity)
                .listRowSeparator(.hidden)
        } else if let message = viewModel.nextPageErrorMessage {
            VStack(spacing: 8) {
                Text(message)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Tentar novamente") {
                    Task { await viewModel.loadNextPage() }
                }
            }
            .frame(maxWidth: .infinity)
            .listRowSeparator(.hidden)
        }
    }
}
