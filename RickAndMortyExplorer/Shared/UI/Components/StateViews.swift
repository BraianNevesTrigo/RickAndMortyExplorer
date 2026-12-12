import SwiftUI

struct LoadingStateView: View {
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct ErrorStateView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("Ops!", systemImage: "exclamationmark.triangle")
        } description: {
            Text(message)
        } actions: {
            Button("Tentar novamente", action: retry)
                .buttonStyle(.borderedProminent)
        }
    }
}

#Preview("Loading") {
    LoadingStateView(message: "Carregando personagens...")
}

#Preview("Error") {
    ErrorStateView(message: "Sem conexão com a internet.") {}
}
