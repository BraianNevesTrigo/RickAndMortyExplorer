import Foundation

/// Mantém as imagens dos favoritos guardadas localmente, para a aba de favoritos
/// funcionar offline.
///
/// Fica separado porque é usado pelo repositório de favoritos e implementado pelo
/// `ImageLoader`: o repositório não precisa saber como imagens são baixadas.
protocol FavoriteImageCaching: Sendable {
    func pinImage(at url: URL) async
    func unpinImage(at url: URL) async
}
