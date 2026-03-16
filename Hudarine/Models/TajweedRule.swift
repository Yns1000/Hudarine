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
        case .hamzaWasl: return "Hamzat ul-Wasl"
        case .silent: return "Silent"
        case .laamShamsiyya: return "Laam Shamsiyyah"
        case .maddaNormal: return "Madda Normal"
        case .maddaPermissible: return "Madda Permissible"
        case .maddaNecessary: return "Madda Obligatory"
        case .qalqala: return "Qalqalah"
        case .maddaOblique: return "Madda Oblique"
        case .iqlab: return "Iqlab"
        case .ikhfaShafawi: return "Ikhfa Shafawi"
        case .ikhfa: return "Ikhfa"
        case .idgham: return "Idgham"
        case .idghamShafawi: return "Idgham Shafawi"
        case .ghunna: return "Ghunnah"
        case .ikhfaa: return "Ikhfa Haqiqi"
        case .idghamNoGhunna: return "Idgham without Ghunnah"
        case .idghamGhunna: return "Idgham with Ghunnah"
        }
    }

    var ruleDescription: String {
        switch self {
        case .hamzaWasl: return "The Hamza is silent when connecting words. Do not pronounce the Alif; connect directly to the next letter."
        case .silent: return "This letter is written but not pronounced. Skip it during recitation."
        case .laamShamsiyya: return "The Laam of the definite article (Al) is silent. Assimilate it into the following Sun letter."
        case .maddaNormal: return "Stretch the vowel for 2 counts (harakaat). A natural elongation of Alif, Waw, or Ya."
        case .maddaPermissible: return "Stretch the vowel for 2, 4, or 6 counts. The length is flexible depending on the recitation style."
        case .maddaNecessary: return "Stretch the vowel for exactly 6 counts. This elongation is mandatory and must be observed."
        case .qalqala: return "Bounce or echo the letter. Pronounce it with a slight jerking sound, especially at stops."
        case .maddaOblique: return "Stretch the vowel for 4 or 5 counts. This occurs when a Hamza precedes a Madd letter."
        case .iqlab: return "Convert the Noon Sakinah or Tanween into a Meem sound with a nasal hum before the letter Ba."
        case .ikhfaShafawi: return "Partially hide the Meem Sakinah with a light nasalization before the letter Ba."
        case .ikhfa: return "Partially hide the Noon Sakinah or Tanween. Pronounce it between Izhar and Idgham with nasalization."
        case .idgham: return "Merge the Noon Sakinah or Tanween into the following letter, making them one sound."
        case .idghamShafawi: return "Merge the Meem Sakinah into a following Meem, doubling the sound with Ghunnah."
        case .ghunna: return "Produce a nasal humming sound from the nose for 2 counts. Accompanies Noon and Meem Mushaddad."
        case .ikhfaa: return "A concealment of Noon Sakinah or Tanween before specific letters, with light nasalization."
        case .idghamNoGhunna: return "Merge fully into Laam or Ra without any nasal sound. The Noon disappears completely."
        case .idghamGhunna: return "Merge into Ya, Noon, Meem, or Waw with a nasal hum (Ghunnah) lasting 2 counts."
        }
    }
}

struct TajweedSegment: Identifiable, Hashable {
    let id = UUID()
    let text: String
    let rule: TajweedRule?
    let rawText: String
}
