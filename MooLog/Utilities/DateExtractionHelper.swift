//
//  DateExtractionHelper.swift
//  MooLog
//

import Foundation

enum DateExtractionHelper {
    static func extract(from text: String) -> Date? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let patterns: [(String, [String])] = [
            (#"(\d{4})[/-](\d{1,2})[/-](\d{1,2})"#, ["yyyy/M/d", "yyyy-MM-dd"]),
            (#"(\d{4})年(\d{1,2})月(\d{1,2})日"#, ["yyyy年M月d日"]),
        ]

        for (pattern, formats) in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern),
                  let match = regex.firstMatch(in: trimmed, range: NSRange(trimmed.startIndex..., in: trimmed)),
                  match.numberOfRanges >= 4,
                  let yearRange = Range(match.range(at: 1), in: trimmed),
                  let monthRange = Range(match.range(at: 2), in: trimmed),
                  let dayRange = Range(match.range(at: 3), in: trimmed),
                  let year = Int(trimmed[yearRange]),
                  let month = Int(trimmed[monthRange]),
                  let day = Int(trimmed[dayRange]) else {
                continue
            }

            var components = DateComponents()
            components.year = year
            components.month = month
            components.day = day

            var calendar = Calendar.current
            calendar.locale = Locale(identifier: "zh_CN")
            if let date = calendar.date(from: components) {
                return date
            }

            let normalized = String(format: "%04d/%d/%d", year, month, day)
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "zh_CN")
            for format in formats {
                formatter.dateFormat = format
                if let date = formatter.date(from: normalized) ?? formatter.date(from: trimmed) {
                    return date
                }
            }
        }

        return nil
    }
}
