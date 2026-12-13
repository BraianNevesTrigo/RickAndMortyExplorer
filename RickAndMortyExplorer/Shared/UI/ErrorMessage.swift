import Foundation

/// Traduz erros de domínio em mensagens para o usuário.
enum ErrorMessage {
    static func text(for error: Error) -> String {
        switch error as? DomainError {
        case .noConnection:
            return "Sem conexão com a internet. Verifique sua rede e tente novamente."
        case .notFound:
            return "Não encontramos o que você procurava."
        case .server:
            return "O servidor está instável no momento. Tente novamente em instantes."
        case .rateLimited:
            return "Muitas requisições em pouco tempo. Aguarde alguns segundos e tente novamente."
        case .invalidData:
            return "Recebemos uma resposta inesperada do servidor."
        case .unknown, .none:
            return "Algo deu errado. Tente novamente."
        }
    }
}
