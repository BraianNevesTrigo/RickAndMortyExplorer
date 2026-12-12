import SwiftUI

extension CharacterStatus {
    var displayName: String {
        switch self {
        case .alive: return "Vivo"
        case .dead: return "Morto"
        case .unknown: return "Desconhecido"
        }
    }

    var color: Color {
        switch self {
        case .alive: return .green
        case .dead: return .red
        case .unknown: return .gray
        }
    }
}

extension CharacterGender {
    var displayName: String {
        switch self {
        case .female: return "Feminino"
        case .male: return "Masculino"
        case .genderless: return "Sem gênero"
        case .unknown: return "Desconhecido"
        }
    }
}
