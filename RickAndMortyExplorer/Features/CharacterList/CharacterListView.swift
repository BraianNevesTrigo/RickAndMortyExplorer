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
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    statusFilterMenu
                }
            }
            .task {
                await viewModel.onAppear()
            }
    }

    private var statusFilterMenu: some View {
        Menu {
            filterButton(title: "Todos", status: nil)
            ForEach(CharacterStatus.allCases, id: \.self) { status in
                filterButton(title: status.displayName, status: status)
            }
        } label: {
            Label(
                "Filtrar por status",
                systemImage: viewModel.selectedStatus == nil
                    ? "line.3.horizontal.decrease.circle"
                    : "line.3.horizontal.decrease.circle.fill"
            )
        }
        .accessibilityValue(viewModel.selectedStatus?.displayName ?? "Todos")
    }

    private func filterButton(title: String, status: CharacterStatus?) -> some View {
        Button {
            Task { await viewModel.selectStatus(status) }
        } label: {
            if viewModel.selectedStatus == status {
                Label(title, systemImage: "checkmark")
            } else {
                Text(title)
            }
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
                description: Text(
                    viewModel.selectedStatus == nil
                        ? "Não há personagens para mostrar."
                        : "Nenhum personagem com o status selecionado."
                )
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
                .accessibilityHint("Abre os detalhes do personagem")
                .onAppear {
                    viewModel.onItemAppear(character)
                }
            }

            paginationFooter
        }
        .listStyle(.plain)
        .safeAreaInset(edge: .top) {
            if let message = viewModel.refreshErrorMessage {
                ListBanner(text: message, systemImage: "exclamationmark.triangle")
            } else if viewModel.isShowingCachedData {
                ListBanner(text: "Você está offline. Mostrando a última lista carregada.", systemImage: "wifi.slash")
            }
        }
        .refreshable {
            await viewModel.refresh()
        }
    }

    @ViewBuilder
    private var paginationFooter: some View {
        if viewModel.showsPaginationFooter {
            ProgressView()
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .listRowSeparator(.hidden)
                // Nova identidade a cada página: contorna o bug do SwiftUI em que um
                // ProgressView reaproveitado numa List fica invisível.
                .id(viewModel.characters.count)
                .accessibilityLabel("Carregando mais personagens")
                .onAppear {
                    viewModel.onPaginationFooterAppear()
                }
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

private struct ListBanner: View {
    let text: String
    let systemImage: String

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.footnote.weight(.medium))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .padding(.horizontal)
            .background(Color.yellow.opacity(0.25))
    }
}
