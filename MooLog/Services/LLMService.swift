//
//  LLMService.swift
//  MooLog
//

import Foundation

struct LLMChatMessage {
    let role: String
    let content: String
}

enum LLMService {
    static func chatCompletion(
        prompt: String,
        settings: LLMSettings,
        temperature: Double = 0.2
    ) async throws -> String {
        try await chatCompletion(
            messages: [LLMChatMessage(role: "user", content: prompt)],
            settings: settings,
            temperature: temperature
        )
    }

    static func chatCompletion(
        messages: [LLMChatMessage],
        settings: LLMSettings,
        temperature: Double = 0.2
    ) async throws -> String {
        guard let apiKey = LLMSettings.storedAPIKey(for: settings.provider) else {
            throw ParserError.missingAPIKey
        }

        let apiMessages = messages.map { ["role": $0.role, "content": $0.content] }
        let body: [String: Any] = [
            "model": settings.resolvedModel,
            "messages": apiMessages,
            "temperature": temperature
        ]

        guard let url = URL(string: "\(settings.resolvedBaseURL)/chat/completions") else {
            throw ParserError.invalidConfiguration
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ParserError.apiFailure
        }

        guard (200..<300).contains(http.statusCode) else {
            if let apiError = try? JSONDecoder().decode(APIErrorResponse.self, from: data),
               let message = apiError.error?.message, !message.isEmpty {
                throw ParserError.apiFailureWithMessage(message)
            }
            throw ParserError.apiFailure
        }

        let completion = try JSONDecoder().decode(ChatCompletionResponse.self, from: data)
        guard let message = completion.choices.first?.message.content,
              !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ParserError.emptyResponse
        }
        return message
    }

    static func extractJSON(from text: String) -> String {
        var cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)

        if let regex = try? NSRegularExpression(pattern: "```(?:json)?\\s*([\\s\\S]*?)```", options: .caseInsensitive),
           let match = regex.firstMatch(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned)),
           let range = Range(match.range(at: 1), in: cleaned) {
            cleaned = String(cleaned[range]).trimmingCharacters(in: .whitespacesAndNewlines)
        }

        if let start = cleaned.firstIndex(of: "["),
           let end = cleaned.lastIndex(of: "]"),
           start < end {
            return String(cleaned[start...end])
        }
        if let start = cleaned.firstIndex(of: "{"),
           let end = cleaned.lastIndex(of: "}"),
           start < end {
            return String(cleaned[start...end])
        }
        return cleaned
    }
}

private struct APIErrorResponse: Decodable {
    struct ErrorDetail: Decodable {
        let message: String?
    }
    let error: ErrorDetail?
}

private struct ChatCompletionResponse: Decodable {
    struct Choice: Decodable {
        struct Message: Decodable {
            let content: String
        }
        let message: Message
    }
    let choices: [Choice]
}

enum ParserError: LocalizedError {
    case missingAPIKey
    case invalidConfiguration
    case apiFailure
    case apiFailureWithMessage(String)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .missingAPIKey: "请先在设置中配置 LLM API Key"
        case .invalidConfiguration: "LLM 配置无效"
        case .apiFailure: "LLM 请求失败，请检查网络与 API Key"
        case .apiFailureWithMessage(let message): message
        case .emptyResponse: "LLM 未返回有效结果"
        }
    }
}
