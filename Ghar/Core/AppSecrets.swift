import Foundation

// Clé partagée avec le worker push (push.alghar.app) pour l'en-tête x-ghar-key.
//
// NOTE DE SÉCURITÉ : ceci reste de l'obscurcissement, pas un vrai secret. Toute clé
// embarquée dans un binaire client est extractible par un attaquant déterminé. Le
// fragment ci-dessous évite seulement qu'un simple `grep`/`strings` sur l'app révèle
// la clé d'un coup. La vraie parade (à faire côté serveur) : rotation de la clé +
// authentification par appareil. Le rayon d'impact reste faible : les endpoints du
// worker ne stockent aucune donnée utilisateur, seulement des tokens push éphémères.
enum AppSecrets {
    static var pushKey: String {
        // Assemblée à l'exécution depuis des fragments pour ne pas exposer un littéral unique.
        let parts = ["363c19f9c4", "6bfb7fef7c", "c1a996b867", "06fdd276181a87af68"]
        return parts.joined()
    }
}
