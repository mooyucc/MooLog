//
//  LLMSettings.swift
//  MooLog
//

import Foundation

enum LLMProvider: String, CaseIterable, Identifiable, Codable {
    // 国内
    case deepSeek = "DeepSeek"
    case qwen = "通义千问"
    case zhipu = "智谱 GLM"
    case moonshot = "Kimi"
    case doubao = "豆包"
    case hunyuan = "腾讯混元"
    case minimax = "MiniMax"
    case siliconFlow = "硅基流动"
    // 国际
    case openAI = "OpenAI"
    case gemini = "Google Gemini"
    case xai = "xAI"
    case mistral = "Mistral"
    case groq = "Groq"
    case together = "Together AI"
    case perplexity = "Perplexity"
    case openRouter = "OpenRouter"
    case cohere = "Cohere"
    // 本地 / 自定义
    case ollama = "Ollama"
    case custom = "自定义"

    var id: String { rawValue }

    var defaultBaseURL: String {
        switch self {
        case .deepSeek: "https://api.deepseek.com/v1"
        case .qwen: "https://dashscope.aliyuncs.com/compatible-mode/v1"
        case .zhipu: "https://open.bigmodel.cn/api/paas/v4"
        case .moonshot: "https://api.moonshot.cn/v1"
        case .doubao: "https://ark.cn-beijing.volces.com/api/v3"
        case .hunyuan: "https://api.hunyuan.cloud.tencent.com/v1"
        case .minimax: "https://api.minimaxi.com/v1"
        case .siliconFlow: "https://api.siliconflow.cn/v1"
        case .openAI: "https://api.openai.com/v1"
        case .gemini: "https://generativelanguage.googleapis.com/v1beta/openai"
        case .xai: "https://api.x.ai/v1"
        case .mistral: "https://api.mistral.ai/v1"
        case .groq: "https://api.groq.com/openai/v1"
        case .together: "https://api.together.xyz/v1"
        case .perplexity: "https://api.perplexity.ai"
        case .openRouter: "https://openrouter.ai/api/v1"
        case .cohere: "https://api.cohere.com/compatibility/v1"
        case .ollama: "http://127.0.0.1:11434/v1"
        case .custom: ""
        }
    }

    var presetModels: [String] {
        switch self {
        case .deepSeek:
            ["deepseek-chat", "deepseek-reasoner"]
        case .qwen:
            ["qwen-plus", "qwen-turbo", "qwen-max", "qwen2.5-72b-instruct"]
        case .zhipu:
            ["glm-4.7", "glm-4.7-flash", "glm-4-flash", "glm-4-long"]
        case .moonshot:
            ["kimi-k2.5", "moonshot-v1-8k", "moonshot-v1-32k", "moonshot-v1-128k"]
        case .doubao:
            ["doubao-seed-1-6-250615", "doubao-1-5-pro-32k-250115", "doubao-1-5-lite-32k-250115"]
        case .hunyuan:
            ["hunyuan-turbos-latest", "hunyuan-turbo-latest", "hunyuan-pro", "hunyuan-standard"]
        case .minimax:
            ["MiniMax-M2.5", "MiniMax-M2.5-highspeed", "MiniMax-M2.1", "MiniMax-M2.7"]
        case .siliconFlow:
            ["deepseek-ai/DeepSeek-V3", "Qwen/Qwen2.5-72B-Instruct", "THUDM/glm-4-9b-chat"]
        case .openAI:
            ["gpt-4o-mini", "gpt-4o", "gpt-4.1-mini", "gpt-4.1", "o3-mini"]
        case .gemini:
            ["gemini-2.5-flash", "gemini-2.5-flash-lite", "gemini-2.0-flash", "gemini-2.5-pro-preview"]
        case .xai:
            ["grok-3", "grok-3-mini", "grok-2-latest"]
        case .mistral:
            ["mistral-small-latest", "mistral-large-latest", "codestral-latest"]
        case .groq:
            ["llama-3.3-70b-versatile", "llama-3.1-8b-instant", "mixtral-8x7b-32768"]
        case .together:
            ["meta-llama/Llama-3.3-70B-Instruct-Turbo", "Qwen/Qwen2.5-72B-Instruct-Turbo"]
        case .perplexity:
            ["sonar", "sonar-pro", "sonar-reasoning-pro"]
        case .openRouter:
            ["openai/gpt-4o-mini", "google/gemini-2.5-flash", "anthropic/claude-sonnet-4", "deepseek/deepseek-chat"]
        case .cohere:
            ["command-r-plus-08-2024", "command-r-08-2024", "command-a-03-2025"]
        case .ollama:
            ["qwen2.5", "llama3.3", "deepseek-r1", "gemma2"]
        case .custom:
            []
        }
    }

    var defaultModel: String {
        presetModels.first ?? ""
    }

    var apiKeyHint: String {
        switch self {
        case .deepSeek: "在 platform.deepseek.com 获取"
        case .qwen: "在 dashscope.console.aliyun.com 获取"
        case .zhipu: "在 bigmodel.cn 控制台获取"
        case .moonshot: "在 platform.moonshot.cn 获取"
        case .doubao: "在 console.volcengine.com/ark 获取，模型 ID 见控制台"
        case .hunyuan: "在 cloud.tencent.com/product/hunyuan 获取"
        case .minimax: "在 platform.minimaxi.com 获取"
        case .siliconFlow: "在 cloud.siliconflow.cn 获取"
        case .openAI: "在 platform.openai.com 获取"
        case .gemini: "在 aistudio.google.com 获取 API Key"
        case .xai: "在 console.x.ai 获取"
        case .mistral: "在 console.mistral.ai 获取"
        case .groq: "在 console.groq.com 获取"
        case .together: "在 api.together.ai 获取"
        case .perplexity: "在 perplexity.ai/settings/api 获取"
        case .openRouter: "在 openrouter.ai/keys 获取"
        case .cohere: "在 dashboard.cohere.com 获取"
        case .ollama: "本地部署通常无需 Key，可填写 ollama 作为占位"
        case .custom: "填写对应服务商提供的 Key"
        }
    }

    var keychainAccount: String {
        switch self {
        case .deepSeek: "llm.apiKey.deepSeek"
        case .qwen: "llm.apiKey.qwen"
        case .zhipu: "llm.apiKey.zhipu"
        case .moonshot: "llm.apiKey.moonshot"
        case .doubao: "llm.apiKey.doubao"
        case .hunyuan: "llm.apiKey.hunyuan"
        case .minimax: "llm.apiKey.minimax"
        case .siliconFlow: "llm.apiKey.siliconFlow"
        case .openAI: "llm.apiKey.openAI"
        case .gemini: "llm.apiKey.gemini"
        case .xai: "llm.apiKey.xai"
        case .mistral: "llm.apiKey.mistral"
        case .groq: "llm.apiKey.groq"
        case .together: "llm.apiKey.together"
        case .perplexity: "llm.apiKey.perplexity"
        case .openRouter: "llm.apiKey.openRouter"
        case .cohere: "llm.apiKey.cohere"
        case .ollama: "llm.apiKey.ollama"
        case .custom: "llm.apiKey.custom"
        }
    }
}

struct LLMSettings {
    static let legacyAPIKeyAccount = "llm.apiKey"
    private static let providerKey = "llm.provider"
    private static let baseURLKey = "llm.baseURL"
    private static let modelKey = "llm.model"
    private static let legacyAPIKeyKey = "llm.apiKey"

    var provider: LLMProvider
    var baseURL: String
    var model: String

    static func load() -> LLMSettings {
        migrateLegacyAPIKeyIfNeeded()

        let defaults = UserDefaults.standard
        let providerRaw = defaults.string(forKey: providerKey) ?? LLMProvider.deepSeek.rawValue
        let provider = LLMProvider(rawValue: providerRaw) ?? .deepSeek

        return LLMSettings(
            provider: provider,
            baseURL: defaults.string(forKey: baseURLKey) ?? provider.defaultBaseURL,
            model: defaults.string(forKey: modelKey) ?? provider.defaultModel
        )
    }

    func save(apiKey: String?) {
        save(apiKey: apiKey, for: provider)
    }

    func save(apiKey: String?, for provider: LLMProvider) {
        let defaults = UserDefaults.standard
        defaults.set(provider.rawValue, forKey: Self.providerKey)
        defaults.set(baseURL.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Self.baseURLKey)
        defaults.set(model.trimmingCharacters(in: .whitespacesAndNewlines), forKey: Self.modelKey)

        if let apiKey {
            let trimmed = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
            let account = provider.keychainAccount
            if trimmed.isEmpty {
                _ = KeychainHelper.delete(account: account)
            } else {
                _ = KeychainHelper.save(trimmed, account: account)
            }
        }
    }

    func deleteAPIKey() {
        deleteAPIKey(for: provider)
    }

    func deleteAPIKey(for provider: LLMProvider) {
        _ = KeychainHelper.delete(account: provider.keychainAccount)
    }

    static func storedAPIKey(for provider: LLMProvider) -> String? {
        KeychainHelper.load(account: provider.keychainAccount)
    }

    static func hasStoredAPIKey(for provider: LLMProvider) -> Bool {
        KeychainHelper.hasValue(account: provider.keychainAccount)
    }

    static var configuredProviders: [LLMProvider] {
        LLMProvider.allCases.filter { hasStoredAPIKey(for: $0) }
    }

    var isConfigured: Bool {
        Self.hasStoredAPIKey(for: provider)
    }

    var configurationLabel: String {
        "\(provider.rawValue) · \(resolvedModel)"
    }

    var resolvedBaseURL: String {
        let trimmed = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return provider.defaultBaseURL
    }

    var resolvedModel: String {
        let trimmed = model.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        return provider.defaultModel
    }

    var usesPresetModel: Bool {
        provider.presetModels.contains(model)
    }

    private static func migrateLegacyAPIKeyIfNeeded() {
        let defaults = UserDefaults.standard
        guard let legacyKey = defaults.string(forKey: legacyAPIKeyKey),
              !legacyKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }

        let providerRaw = defaults.string(forKey: providerKey) ?? LLMProvider.deepSeek.rawValue
        let provider = LLMProvider(rawValue: providerRaw) ?? .deepSeek
        let account = provider.keychainAccount

        if !KeychainHelper.hasValue(account: account) {
            _ = KeychainHelper.save(legacyKey, account: account)
        }
        if KeychainHelper.hasValue(account: legacyAPIKeyAccount) {
            _ = KeychainHelper.delete(account: legacyAPIKeyAccount)
        }
        defaults.removeObject(forKey: legacyAPIKeyKey)
    }
}

extension Notification.Name {
    static let llmSettingsDidChange = Notification.Name("llmSettingsDidChange")
}
