import SwiftUI

/// Imagem do personagem com placeholder.
/// Usa `AsyncImage`, que se apoia no `URLCache` configurado no início do app.
struct CharacterAvatarView: View {
    let url: URL?

    var body: some View {
        AsyncImage(url: url) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .scaledToFill()
            case .failure:
                placeholder(systemImage: "person.crop.circle.badge.exclamationmark")
            case .empty:
                placeholder(systemImage: "person.crop.circle")
                    .overlay { ProgressView() }
            @unknown default:
                placeholder(systemImage: "person.crop.circle")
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
