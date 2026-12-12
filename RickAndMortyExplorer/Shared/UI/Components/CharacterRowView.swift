import SwiftUI

struct CharacterRowView: View {
    let character: RMCharacter
    let isFavorite: Bool

    var body: some View {
        HStack(spacing: 12) {
            CharacterAvatarView(url: character.imageURL)
                .frame(width: 56, height: 56)
                .clipShape(Circle())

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

            Spacer(minLength: 8)

            if isFavorite {
                Image(systemName: "heart.fill")
                    .foregroundStyle(.pink)
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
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
