import Foundation

struct TajweedParser {

    private static let tagPattern = "\\[([a-z])(?::\\d+)?\\[([^\\]]*)\\]"

    static func plainText(from text: String) -> String {
        parse(text: text).map(\.text).joined()
    }

    static func parse(text: String) -> [TajweedSegment] {
        guard let regex = try? NSRegularExpression(pattern: tagPattern, options: []) else {
            return [TajweedSegment(text: text, rule: nil, rawText: text)]
        }

        let nsString = text as NSString
        let fullRange = NSRange(location: 0, length: nsString.length)
        let matches = regex.matches(in: text, options: [], range: fullRange)

        var segments: [TajweedSegment] = []
        var lastEnd = 0

        for match in matches {
            let matchRange = match.range

            if matchRange.location > lastEnd {
                let plainRange = NSRange(location: lastEnd, length: matchRange.location - lastEnd)
                let plainText = nsString.substring(with: plainRange)
                if !plainText.isEmpty {
                    segments.append(TajweedSegment(text: plainText, rule: nil, rawText: plainText))
                }
            }

            let ruleCodeRange = match.range(at: 1)
            let contentRange = match.range(at: 2)

            let ruleCode = nsString.substring(with: ruleCodeRange)
            let content = nsString.substring(with: contentRange)
            let rawMatch = nsString.substring(with: matchRange)

            let rule = TajweedRule(rawValue: ruleCode)
            segments.append(TajweedSegment(text: content, rule: rule, rawText: rawMatch))

            lastEnd = matchRange.location + matchRange.length
        }

        if lastEnd < nsString.length {
            let remaining = nsString.substring(from: lastEnd)
            if !remaining.isEmpty {
                segments.append(TajweedSegment(text: remaining, rule: nil, rawText: remaining))
            }
        }

        return segments
    }
}
