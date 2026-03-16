import Foundation
import SwiftData

@Model
final class BookmarkedAyah {
    @Attribute(.unique) var identifier: String
    var surahNumber: Int
    var ayahNumber: Int
    var surahName: String
    var arabicText: String
    var translation: String
    var dateAdded: Date

    init(
        surahNumber: Int,
        ayahNumber: Int,
        surahName: String,
        arabicText: String,
        translation: String,
        dateAdded: Date = Date()
    ) {
        self.identifier = "\(surahNumber)-\(ayahNumber)"
        self.surahNumber = surahNumber
        self.ayahNumber = ayahNumber
        self.surahName = surahName
        self.arabicText = arabicText
        self.translation = translation
        self.dateAdded = dateAdded
    }
}
