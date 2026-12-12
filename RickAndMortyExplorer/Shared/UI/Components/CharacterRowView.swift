import SwiftUI

struct CharacterRowView: View {
    let character: RMCharacter
    let isFavorite: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Acompanha o tamanho de fonte escolhido pelo usuário.
    @ScaledMetric(relativeTo: .headline) private var avatarSize: CGFloat = 56

    var body: some View {
        // Em tamanhos de acessibilidade o conteúdo vai para baixo da imagem,
        // evitando nomes cortados em uma linha estreita.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))

        layout {
            CharacterAvatarView(url: character.imageURL)
                .frame(width: avatarSize, height: avatarSize)
                .clipShape(Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(character.name)
                    .font(.headline)
                    .foregroundStyle(.primary)
                HStack(spacing: 4) {
                    StatusBadge(status: character.status)
                    Text("· \(character.species)")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }

            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: 8)
            }

            if isFavorite {
                Image(systemName: "heart.fill")
                    .foregroundStyle(.pink)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityDescription)
    }

    private var accessibilityDescription: String {
        var parts = [character.name, character.status.displayName, character.species]
        if isFavorite {
            parts.append("Favorito")
        }
        return parts.joined(separator: ", ")
    }
}

#Preview {
    List {
        CharacterRowView(
            character: RMCharacter(
                id: 1, name: "Rick Sanchez", status: .alive, species: "Human", type: "",
                gender: .male, origin: "Earth (C-137)", location: "Citadel of Ricks",
                imageURL: URL(string: "https://rickandmortyapi.com/api/character/avatar/1.jpeg"),
                episodeCount: 51
            ),
            isFavorite: true
        )
    }
}
