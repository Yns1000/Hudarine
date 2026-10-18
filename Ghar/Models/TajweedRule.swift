import SwiftUI

enum TajweedRule: String, CaseIterable, Identifiable {
    case hamzaWasl = "h"
    case silent = "s"
    case laamShamsiyya = "l"
    case maddaNormal = "n"
    case maddaPermissible = "p"
    case maddaNecessary = "m"
    case qalqala = "q"
    case maddaOblique = "o"
    case iqlab = "c"
    case ikhfaShafawi = "f"
    case ikhfa = "w"
    case idgham = "i"
    case idghamShafawi = "a"
    case ghunna = "g"
    case ikhfaa = "u"
    case idghamNoGhunna = "d"
    case idghamGhunna = "b"

    var id: String { rawValue }

    var color: Color {
        switch self {
        case .hamzaWasl: return Color(hex: "AAAAAA")
        case .silent: return Color(hex: "AAAAAA")
        case .laamShamsiyya: return Color(hex: "AAAAAA")
        case .maddaNormal: return Color(hex: "537FFF")
        case .maddaPermissible: return Color(hex: "4050FF")
        case .maddaNecessary: return Color(hex: "000EBC")
        case .qalqala: return Color(hex: "DD0008")
        case .maddaOblique: return Color(hex: "265900")
        case .iqlab: return Color(hex: "26BFFD")
        case .ikhfaShafawi: return Color(hex: "D500B7")
        case .ikhfa: return Color(hex: "D500B7")
        case .idgham: return Color(hex: "169777")
        case .idghamShafawi: return Color(hex: "169777")
        case .ghunna: return Color(hex: "FF7E1E")
        case .ikhfaa: return Color(hex: "D500B7")
        case .idghamNoGhunna: return Color(hex: "169777")
        case .idghamGhunna: return Color(hex: "169777")
        }
    }

    var displayName: String {
        switch self {
        case .hamzaWasl: return String(localized: "Hamzat ul-Wasl", bundle: LanguageManager.bundle)
        case .silent: return String(localized: "Silent", bundle: LanguageManager.bundle)
        case .laamShamsiyya: return String(localized: "Laam Shamsiyyah", bundle: LanguageManager.bundle)
        case .maddaNormal: return String(localized: "Madda Normal", bundle: LanguageManager.bundle)
        case .maddaPermissible: return String(localized: "Madda Permissible", bundle: LanguageManager.bundle)
        case .maddaNecessary: return String(localized: "Madda Obligatory", bundle: LanguageManager.bundle)
        case .qalqala: return String(localized: "Qalqalah", bundle: LanguageManager.bundle)
        case .maddaOblique: return String(localized: "Madda Oblique", bundle: LanguageManager.bundle)
        case .iqlab: return String(localized: "Iqlab", bundle: LanguageManager.bundle)
        case .ikhfaShafawi: return String(localized: "Ikhfa Shafawi", bundle: LanguageManager.bundle)
        case .ikhfa: return String(localized: "Ikhfa", bundle: LanguageManager.bundle)
        case .idgham: return String(localized: "Idgham", bundle: LanguageManager.bundle)
        case .idghamShafawi: return String(localized: "Idgham Shafawi", bundle: LanguageManager.bundle)
        case .ghunna: return String(localized: "Ghunnah", bundle: LanguageManager.bundle)
        case .ikhfaa: return String(localized: "Ikhfa Haqiqi", bundle: LanguageManager.bundle)
        case .idghamNoGhunna: return String(localized: "Idgham without Ghunnah", bundle: LanguageManager.bundle)
        case .idghamGhunna: return String(localized: "Idgham with Ghunnah", bundle: LanguageManager.bundle)
        }
    }

    var ruleDescription: String {
        switch self {
        case .hamzaWasl: return String(localized: "The Hamza is silent when connecting words. Do not pronounce the Alif; connect directly to the next letter.", bundle: LanguageManager.bundle)
        case .silent: return String(localized: "This letter is written but not pronounced. Skip it during recitation.", bundle: LanguageManager.bundle)
        case .laamShamsiyya: return String(localized: "The Laam of the definite article (Al) is silent. Assimilate it into the following Sun letter.", bundle: LanguageManager.bundle)
        case .maddaNormal: return String(localized: "Stretch the vowel for 2 counts (harakaat). A natural elongation of Alif, Waw, or Ya.", bundle: LanguageManager.bundle)
        case .maddaPermissible: return String(localized: "Stretch the vowel for 2, 4, or 6 counts. The length is flexible depending on the recitation style.", bundle: LanguageManager.bundle)
        case .maddaNecessary: return String(localized: "Stretch the vowel for exactly 6 counts. This elongation is mandatory and must be observed.", bundle: LanguageManager.bundle)
        case .qalqala: return String(localized: "Bounce or echo the letter. Pronounce it with a slight jerking sound, especially at stops.", bundle: LanguageManager.bundle)
        case .maddaOblique: return String(localized: "Stretch the vowel for 4 or 5 counts. This occurs when a Hamza precedes a Madd letter.", bundle: LanguageManager.bundle)
        case .iqlab: return String(localized: "Convert the Noon Sakinah or Tanween into a Meem sound with a nasal hum before the letter Ba.", bundle: LanguageManager.bundle)
        case .ikhfaShafawi: return String(localized: "Partially hide the Meem Sakinah with a light nasalization before the letter Ba.", bundle: LanguageManager.bundle)
        case .ikhfa: return String(localized: "Partially hide the Noon Sakinah or Tanween. Pronounce it between Izhar and Idgham with nasalization.", bundle: LanguageManager.bundle)
        case .idgham: return String(localized: "Merge the Noon Sakinah or Tanween into the following letter, making them one sound.", bundle: LanguageManager.bundle)
        case .idghamShafawi: return String(localized: "Merge the Meem Sakinah into a following Meem, doubling the sound with Ghunnah.", bundle: LanguageManager.bundle)
        case .ghunna: return String(localized: "Produce a nasal humming sound from the nose for 2 counts. Accompanies Noon and Meem Mushaddad.", bundle: LanguageManager.bundle)
        case .ikhfaa: return String(localized: "A concealment of Noon Sakinah or Tanween before specific letters, with light nasalization.", bundle: LanguageManager.bundle)
        case .idghamNoGhunna: return String(localized: "Merge fully into Laam or Ra without any nasal sound. The Noon disappears completely.", bundle: LanguageManager.bundle)
        case .idghamGhunna: return String(localized: "Merge into Ya, Noon, Meem, or Waw with a nasal hum (Ghunnah) lasting 2 counts.", bundle: LanguageManager.bundle)
        }
    }
}

struct TajweedSegment: Identifiable, Hashable {
    let id = UUID()
    let text: String
    let rule: TajweedRule?
    let rawText: String
}
