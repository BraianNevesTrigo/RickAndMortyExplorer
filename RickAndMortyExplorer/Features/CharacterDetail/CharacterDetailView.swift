import SwiftUI

struct CharacterDetailView: View {
    @State private var viewModel: CharacterDetailViewModel

    init(viewModel: CharacterDetailViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var character: RMCharacter { viewModel.character }

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                header
                infoSection
            }
            .padding()
        }
        .navigationTitle(character.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                favoriteButton
            }
        }
        .task {
            await viewModel.onAppear()
        }
        .alert("Não foi possível atualizar os favoritos", isPresented: $viewModel.isShowingFavoriteError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Tente novamente em instantes.")
        }
    }

    private var header: some View {
        VStack(spacing: 12) {
            CharacterAvatarView(url: character.imageURL)
                .aspectRatio(1, contentMode: .fit)
                .frame(maxWidth: 280)
                .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                .shadow(radius: 8, y: 4)
                .accessibilityLabel("Foto de \(character.name)")
                .accessibilityAddTraits(.isImage)

            Text(character.name)
                .font(.title.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            StatusBadge(status: character.status)
                .font(.headline)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(character.status.color.opacity(0.15), in: Capsule())
        }
    }

    private var infoSection: some View {
        VStack(spacing: 0) {
            InfoRow(title: "Espécie", value: character.species)
            if !character.type.isEmpty {
                InfoRow(title: "Tipo", value: character.type)
            }
            InfoRow(title: "Gênero", value: character.gender.displayName)
            InfoRow(title: "Origem", value: character.origin)
            InfoRow(title: "Última localização", value: character.location)
            InfoRow(title: "Aparece em", value: episodeCountText, showsDivider: false)
        }
        .padding(.horizontal)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    /// A API informa em quais episódios o personagem aparece; mostramos a contagem.
    /// Muitos personagens aparecem em um só, então o texto deixa claro que é um total.
    private var episodeCountText: String {
        character.episodeCount == 1 ? "1 episódio" : "\(character.episodeCount) episódios"
    }

    private var favoriteButton: some View {
        Button {
            Task { await viewModel.toggleFavoriteTapped() }
        } label: {
            Image(systemName: viewModel.isFavorite ? "heart.fill" : "heart")
                .foregroundStyle(viewModel.isFavorite ? Color.pink : Color.accentColor)
                .contentTransition(.symbolEffect(.replace))
        }
        .disabled(viewModel.isUpdatingFavorite)
        .accessibilityLabel(viewModel.isFavorite ? "Remover dos favoritos" : "Adicionar aos favoritos")
    }
}

private struct InfoRow: View {
    let title: String
    let value: String
    var showsDivider = true

    var body: some View {
        VStack(spacing: 0) {
            LabeledContent(title) {
                Text(value)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.vertical, 12)
            .accessibilityElement(children: .combine)

            if showsDivider {
                Divider()
            }
        }
    }
}
