import Foundation
import SwiftData

@Model
final class Dua {
    var title: String
    var arabicText: String
    var transliteration: String
    var translation: String
    var category: String
    var isFavorite: Bool

    init(
        title: String,
        arabicText: String,
        transliteration: String,
        translation: String,
        category: String,
        isFavorite: Bool = false
    ) {
        self.title = title
        self.arabicText = arabicText
        self.transliteration = transliteration
        self.translation = translation
        self.category = category
        self.isFavorite = isFavorite
    }
}
