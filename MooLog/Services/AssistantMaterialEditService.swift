//
//  AssistantMaterialEditService.swift
//  MooLog
//

import Foundation
import SwiftData

struct AssistantMaterialEdit: Codable, Equatable {
    let materialId: String
    let cleanedSummary: String?
    let summary: String?
}

struct ParsedAssistantReply {
    let displayText: String
    let edits: [AssistantMaterialEdit]
}

struct AssistantMaterialApplyResult {
    let appliedCount: Int
    let skippedCount: Int
    let messages: [String]
}

enum SourceMaterialIDCodec {
    static func encode(_ id: PersistentIdentifier) -> String {
        guard let data = try? JSONEncoder().encode(id) else { return "" }
        return data.base64EncodedString()
    }

    static func decode(_ string: String) -> PersistentIdentifier? {
        guard let data = Data(base64Encoded: string) else { return nil }
        return try? JSONDecoder().decode(PersistentIdentifier.self, from: data)
    }
}

enum AssistantMaterialEditService {
    private static let blockPattern = #"```material-edits\s*([\s\S]*?)```"#

    static func parse(_ message: String) -> ParsedAssistantReply {
        guard let regex = try? NSRegularExpression(pattern: blockPattern, options: .caseInsensitive) else {
            return ParsedAssistantReply(displayText: message.trimmingCharacters(in: .whitespacesAndNewlines), edits: [])
        }

        let range = NSRange(message.startIndex..., in: message)
        guard let match = regex.firstMatch(in: message, range: range),
              let jsonRange = Range(match.range(at: 1), in: message) else {
            return ParsedAssistantReply(displayText: message.trimmingCharacters(in: .whitespacesAndNewlines), edits: [])
        }

        let jsonText = LLMService.extractJSON(from: String(message[jsonRange]))
        let edits = decodeEdits(from: jsonText)
        let displayText = removeEditBlock(from: message).trimmingCharacters(in: .whitespacesAndNewlines)
        return ParsedAssistantReply(displayText: displayText, edits: edits)
    }

    static func displayText(from message: String) -> String {
        parse(message).displayText
    }

    static func apply(
        edits: [AssistantMaterialEdit],
        context: ModelContext
    ) -> AssistantMaterialApplyResult {
        var appliedCount = 0
        var skippedCount = 0
        var messages: [String] = []

        for edit in edits {
            guard let materialID = SourceMaterialIDCodec.decode(edit.materialId),
                  let source = context.model(for: materialID) as? SourceMaterial else {
                skippedCount += 1
                messages.append("未找到素材 \(edit.materialId.prefix(8))…")
                continue
            }

            var didUpdate = false

            if let cleanedSummary = edit.cleanedSummary?.trimmingCharacters(in: .whitespacesAndNewlines),
               !cleanedSummary.isEmpty,
               cleanedSummary != source.cleanedSummary {
                source.cleanedSummary = cleanedSummary
                didUpdate = true
            }

            if let summary = edit.summary?.trimmingCharacters(in: .whitespacesAndNewlines),
               !summary.isEmpty,
               summary != source.llmSummary {
                source.llmSummary = summary
                didUpdate = true
            }

            if didUpdate {
                source.llmProcessedStatus = .done
                appliedCount += 1
            } else {
                skippedCount += 1
                messages.append("素材未发生变化，已跳过")
            }
        }

        if appliedCount > 0 {
            try? context.save()
        }

        return AssistantMaterialApplyResult(
            appliedCount: appliedCount,
            skippedCount: skippedCount,
            messages: messages
        )
    }

    private static func decodeEdits(from jsonText: String) -> [AssistantMaterialEdit] {
        guard let data = jsonText.data(using: .utf8) else { return [] }

        if let edits = try? JSONDecoder().decode([AssistantMaterialEdit].self, from: data) {
            return edits.filter { !$0.materialId.isEmpty }
        }

        if let single = try? JSONDecoder().decode(AssistantMaterialEdit.self, from: data),
           !single.materialId.isEmpty {
            return [single]
        }

        return []
    }

    private static func removeEditBlock(from message: String) -> String {
        guard let regex = try? NSRegularExpression(pattern: blockPattern, options: .caseInsensitive) else {
            return message
        }
        let range = NSRange(message.startIndex..., in: message)
        return regex.stringByReplacingMatches(in: message, range: range, withTemplate: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
