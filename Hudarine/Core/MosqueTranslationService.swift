import Foundation

public struct MosqueTranslationService {
    
    public static func translateArabicName(_ name: String) -> String {
        let tokens = name.components(separatedBy: " ")
        var result: [String] = []

        for token in tokens {
            let trimmed = token.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }

            if trimmed == "-" || trimmed == "–" || trimmed == "—" {
                result.append("-")
            } else if let translation = mosqueNameDictionary[trimmed] {
                result.append(translation)
            } else if !nameIsArabic(trimmed) {
                result.append(trimmed)
            } else if trimmed.hasPrefix("ال") && trimmed.count > 2 {
                let base = String(trimmed.dropFirst(2))
                if let baseTrans = mosqueNameDictionary[base] {
                    result.append("Al-\(baseTrans)")
                } else {
                    result.append(transliterateWord(trimmed))
                }
            } else {
                result.append(transliterateWord(trimmed))
            }
        }

        return result.joined(separator: " ")
    }
    
    public static func nameIsArabic(_ text: String) -> Bool {
        let letters = text.unicodeScalars.filter { CharacterSet.letters.contains($0) }
        guard !letters.isEmpty else { return false }
        let arabicCount = letters.filter { scalar in
            (0x0600...0x06FF).contains(scalar.value) ||
            (0x0750...0x077F).contains(scalar.value) ||
            (0xFB50...0xFDFF).contains(scalar.value) ||
            (0xFE70...0xFEFF).contains(scalar.value)
        }.count
        return Double(arabicCount) / Double(letters.count) > 0.5
    }

    public static func transliterateWord(_ word: String) -> String {
        var input = word
        var prefix = ""

        if input.hasPrefix("ال") && input.count > 2 {
            prefix = "Al-"
            input = String(input.dropFirst(2))
        }

        var out = ""
        for char in input {
            if let latin = arabicCharMap[char] {
                out += latin
            } else if !char.isWhitespace {
                out += String(char)
            }
        }

        guard !out.isEmpty else { return word }
        return prefix + String(out.prefix(1)).uppercased() + String(out.dropFirst())
    }

    private static let mosqueNameDictionary: [String: String] = [
        "مسجد": "Mosque", "المسجد": "Mosque",
        "جامع": "Jami", "الجامع": "Al-Jami",
        "مصلى": "Mussalla", "المصلى": "Mussalla",
        "مركز": "Center", "المركز": "Center",
        "إسلامي": "Islamic", "الإسلامي": "Islamic",
        "أبو": "Abu", "أبي": "Abu",
        "ابن": "Ibn", "بن": "Ben", "آل": "Al",
        "عبد": "Abd", "عبدالله": "Abdallah", "عبدالرحمن": "Abderrahman",
        "محمد": "Mohammed", "أحمد": "Ahmed", "إبراهيم": "Ibrahim",
        "عمر": "Omar", "عثمان": "Othman", "علي": "Ali",
        "خالد": "Khalid", "بلال": "Bilal", "بكر": "Bakr",
        "حسن": "Hassan", "حسين": "Hussein",
        "عيسى": "Issa", "موسى": "Moussa",
        "يوسف": "Youssef", "سليمان": "Suleiman",
        "يحيى": "Yahya", "زكريا": "Zakaria",
        "طارق": "Tarik", "أنس": "Anas",
        "حمزة": "Hamza", "معاذ": "Mouadh",
        "أسامة": "Oussama", "صالح": "Saleh",
        "نوح": "Nouh", "داود": "Daoud",
        "هارون": "Haroun", "آدم": "Adam",
        "إسماعيل": "Ismail", "عائشة": "Aicha",
        "فاطمة": "Fatima", "خديجة": "Khadija",
        "مريم": "Mariam", "سعد": "Saad",
        "سعيد": "Said", "ماعز": "Maaz",
        "أويس": "Owais", "عامر": "Amir",
        "الله": "Allah", "الرحمن": "Ar-Rahman",
        "الرحمة": "Ar-Rahma", "الرحيم": "Ar-Rahim",
        "النور": "An-Nour", "السلام": "As-Salam",
        "الإيمان": "Al-Iman", "الإسلام": "Al-Islam",
        "الهدى": "Al-Houda", "التوحيد": "At-Tawhid",
        "التقوى": "At-Taqwa", "الفتح": "Al-Fath",
        "الفلاح": "Al-Falah", "الإحسان": "Al-Ihsan",
        "البركة": "Al-Baraka", "الحكمة": "Al-Hikma",
        "الخير": "Al-Khayr", "الكبير": "Al-Kabir",
        "العظيم": "Al-Azim", "الشفاء": "Ash-Shifa",
        "الصديق": "As-Siddiq", "الفاروق": "Al-Farouq",
        "الأكبر": "Al-Akbar", "الأنصار": "Al-Ansar",
        "المهاجرين": "Al-Mouhajirine", "الصحابة": "As-Sahaba",
        "الأمين": "Al-Amin", "العزيز": "Al-Aziz",
        "القدس": "Al-Quds", "الأقصى": "Al-Aqsa",
        "المدينة": "Al-Madina", "التوبة": "At-Tawba",
        "و": "Wa",
    ]

    private static let arabicCharMap: [Character: String] = [
        "ا": "a", "أ": "a", "إ": "i", "آ": "a", "ء": "",
        "ب": "b", "ت": "t", "ث": "th", "ج": "j",
        "ح": "h", "خ": "kh", "د": "d", "ذ": "dh",
        "ر": "r", "ز": "z", "س": "s", "ش": "sh",
        "ص": "s", "ض": "d", "ط": "t", "ظ": "dh",
        "ع": "a", "غ": "gh", "ف": "f", "ق": "q",
        "ك": "k", "ل": "l", "م": "m", "ن": "n",
        "ه": "h", "و": "ou", "ي": "i", "ى": "a",
        "ة": "a", "ئ": "i", "ؤ": "ou",
    ]
}
