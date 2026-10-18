import Foundation

// Miroir audio du récitateur par défaut (ar.alafasy), hébergé sur alghar.app.
// Fichiers 64 kbps, qualité de secours si le CDN islamic.network est en panne.
enum AudioMirror {
    // Fonction pure appelée depuis des tâches de téléchargement en arrière-plan :
    // nonisolated pour ne pas être forcée sur le main actor (isolation par défaut du projet).
    nonisolated static func mirrorURL(for url: URL) -> URL? {
        guard url.host?.contains("islamic.network") == true else { return nil }
        let components = url.pathComponents
        guard components.count >= 2,
              components[components.count - 2] == "ar.alafasy",
              let file = components.last, file.hasSuffix(".mp3") else { return nil }
        return URL(string: "https://alghar.app/api/audio/ar.alafasy/\(file)")
    }
}
