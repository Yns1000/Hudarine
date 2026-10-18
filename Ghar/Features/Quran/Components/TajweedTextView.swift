import SwiftUI

struct TajweedTextView: View {
    let rawText: String
    var fontSize: CGFloat = 28
    var interactive: Bool = true
    var isCentered: Bool = false
    var highlightRule: TajweedRule? = nil

    private var attributedText: AttributedString {
        let segments = TajweedParser.parse(text: rawText)
        var result = AttributedString()

        for (i, segment) in segments.enumerated() {
            var part = AttributedString(segment.text)
            if let rule = segment.rule {
                if let highlight = highlightRule, rule != highlight {
                    part.foregroundColor = UIColor(Theme.Colors.textPrimary)
                } else {
                    part.foregroundColor = rule.color
                }
                
                if interactive {
                    var wordPrefix = ""
                    var wordSuffix = ""
                    
                    var j = i - 1
                    while j >= 0 {
                        let seg = segments[j]
                        if let spaceIndex = seg.text.rangeOfCharacter(from: .whitespacesAndNewlines, options: .backwards)?.lowerBound {
                            let suffix = seg.text[seg.text.index(after: spaceIndex)...]
                            wordPrefix = String(suffix) + wordPrefix
                            break
                        } else {
                            wordPrefix = seg.rawText + wordPrefix
                        }
                        j -= 1
                    }
                    
                    var k = i + 1
                    while k < segments.count {
                        let seg = segments[k]
                        if let spaceIndex = seg.text.rangeOfCharacter(from: .whitespacesAndNewlines)?.lowerBound {
                            let prefix = seg.text[..<spaceIndex]
                            wordSuffix += String(prefix)
                            break
                        } else {
                            wordSuffix += seg.rawText
                        }
                        k += 1
                    }
                    
                    let fullWord = wordPrefix + segment.rawText + wordSuffix
                    
                    if let encodedWord = fullWord.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) {
                        part.link = URL(string: "tajweed://\(rule.rawValue)?word=\(encodedWord)")
                    } else {
                        part.link = URL(string: "tajweed://\(rule.rawValue)")
                    }
                }
            } else {
                part.foregroundColor = UIColor(Theme.Colors.textPrimary)
            }
            result.append(part)
        }

        return result
    }

    var body: some View {
        Text(attributedText)
            .font(.system(size: fontSize, weight: .regular, design: .serif))
            .multilineTextAlignment(isCentered ? .center : .trailing)
            .frame(maxWidth: .infinity, alignment: isCentered ? .center : .trailing)
            .environment(\.layoutDirection, .rightToLeft)
            .lineSpacing(12)
    }
}
