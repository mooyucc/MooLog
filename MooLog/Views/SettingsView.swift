//
//  SettingsView.swift
//  MooLog
//

import SwiftUI

private let customModelToken = "__custom__"
private let privacyPolicyURL = URL(string: "https://mooyu.cc/moologprivacy.html")!

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    @State private var provider: LLMProvider
    @State private var baseURL: String
    @State private var modelSelection: String
    @State private var customModel: String
    @State private var apiKeyInput = ""
    @State private var hasStoredKey = LLMSettings.load().isConfigured
    @State private var configuredProviders = LLMSettings.configuredProviders
    @State private var isTestingConnection = false
    @State private var testResult: TestResult?

    init() {
        let settings = LLMSettings.load()
        _provider = State(initialValue: settings.provider)
        _baseURL = State(initialValue: settings.baseURL)
        if settings.usesPresetModel || settings.provider == .custom {
            _modelSelection = State(initialValue: settings.model)
            _customModel = State(initialValue: "")
        } else {
            _modelSelection = State(initialValue: customModelToken)
            _customModel = State(initialValue: settings.model)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: MooLogLayout.sectionSpacing) {
                    configurationStatusBanner

                    llmSection
                    apiKeySection
                    privacySection
                    helpSection
                    versionFooter
                }
                .padding(24)
            }
            .navigationTitle("设置")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel("关闭")
                    .mooLogGlassButtonStyle()
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        saveSettings()
                        dismiss()
                    }
                    .mooLogGlassProminentButtonStyle()
                    .disabled(!canSave)
                }
            }
        }
        #if os(macOS)
        .frame(width: 520, height: 620)
        #endif
    }

    @ViewBuilder
    private var configurationStatusBanner: some View {
        if hasStoredKey {
            MooLogBanner(
                title: "\(provider.rawValue) 已配置",
                message: "API Key 已安全保存在本机钥匙串",
                badge: "已连接",
                style: .success
            )
        } else {
            MooLogBanner(
                title: "尚未配置 API Key",
                message: "配置后可启用采集时的 LLM 自动整理",
                style: .warning
            )
        }
    }

    private var llmSection: some View {
        MooLogCaptureSection(
            title: "大模型",
            systemImage: "sparkles",
            subtitle: "默认使用 DeepSeek，切换服务商会自动更新推荐配置"
        ) {
            MooLogContentCard {
                VStack(alignment: .leading, spacing: MooLogLayout.compactSpacing) {
                    SettingsFieldRow(label: "服务商") {
                        Picker("服务商", selection: $provider) {
                            ForEach(LLMProvider.allCases) { item in
                                HStack {
                                    Text(item.rawValue)
                                    if LLMSettings.hasStoredAPIKey(for: item) {
                                        Spacer()
                                        Image(systemName: "key.fill")
                                            .foregroundStyle(.green)
                                            .font(.caption)
                                    }
                                }
                                .tag(item)
                            }
                        }
                        .labelsHidden()
                        .pickerStyle(.menu)
                        .frame(maxWidth: 220)
                    }
                    .onChange(of: provider) { _, newProvider in
                        if newProvider != .custom {
                            baseURL = newProvider.defaultBaseURL
                            modelSelection = newProvider.defaultModel
                            customModel = ""
                        }
                        hasStoredKey = LLMSettings.hasStoredAPIKey(for: newProvider)
                        apiKeyInput = ""
                        testResult = nil
                    }

                    Divider()

                    if provider == .custom {
                        SettingsFieldRow(label: "Base URL") {
                            TextField("https://api.example.com/v1", text: $baseURL)
                                .textFieldStyle(.roundedBorder)
                                .autocorrectionDisabled()
                                #if os(iOS)
                                .textInputAutocapitalization(.never)
                                #endif
                        }
                    } else {
                        SettingsFieldRow(label: "Base URL") {
                            Text(baseURL)
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.trailing)
                        }
                    }

                    Divider()

                    if provider == .custom {
                        SettingsFieldRow(label: "模型") {
                            TextField("模型名称", text: $customModel)
                                .textFieldStyle(.roundedBorder)
                                .autocorrectionDisabled()
                                #if os(iOS)
                                .textInputAutocapitalization(.never)
                                #endif
                        }
                    } else {
                        SettingsFieldRow(label: "模型") {
                            Picker("模型", selection: $modelSelection) {
                                ForEach(provider.presetModels, id: \.self) { name in
                                    Text(name).tag(name)
                                }
                                Text("自定义").tag(customModelToken)
                            }
                            .labelsHidden()
                            .pickerStyle(.menu)
                            .frame(maxWidth: 220)
                        }

                        if modelSelection == customModelToken {
                            SettingsFieldRow(label: "自定义") {
                                TextField("自定义模型名称", text: $customModel)
                                    .textFieldStyle(.roundedBorder)
                                    .autocorrectionDisabled()
                                    #if os(iOS)
                                    .textInputAutocapitalization(.never)
                                    #endif
                            }
                        }
                    }

                    if !configuredProviders.isEmpty {
                        Divider()

                        HStack(spacing: 6) {
                            Text("已配置 Key")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            ForEach(configuredProviders) { item in
                                MooLogStatusBadge(
                                    text: item.rawValue,
                                    systemImage: "key.fill",
                                    tone: .success
                                )
                            }
                        }
                    }
                }
            }
        }
    }

    private var apiKeySection: some View {
        MooLogCaptureSection(
            title: "API Key",
            systemImage: "key",
            subtitle: provider.apiKeyHint
        ) {
            MooLogContentCard {
                VStack(alignment: .leading, spacing: MooLogLayout.compactSpacing) {
                    SecureField(apiKeyPlaceholder, text: $apiKeyInput)
                        .textFieldStyle(.roundedBorder)
                        .autocorrectionDisabled()
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        #endif

                    if hasStoredKey {
                        HStack {
                            Label("已安全保存 API Key", systemImage: "checkmark.shield")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Button("清除", role: .destructive) {
                                apiKeyInput = ""
                                hasStoredKey = false
                            }
                            .mooLogGlassButtonStyle()
                            .controlSize(.small)
                        }
                    }

                    Text("API Key 使用系统钥匙串加密存储，仅保存在本机，不会上传。")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Divider()

                    HStack {
                        Button {
                            Task { await testConnection() }
                        } label: {
                            HStack(spacing: 8) {
                                Text("测试连接")
                                if isTestingConnection {
                                    ProgressView()
                                        .controlSize(.small)
                                }
                            }
                        }
                        .mooLogGlassButtonStyle()
                        .disabled(!canTestConnection || isTestingConnection)

                        Spacer()

                        if let testResult {
                            Label(testResult.message, systemImage: testResult.icon)
                                .font(.caption)
                                .foregroundStyle(testResult.color)
                        }
                    }
                }
            }
        }
    }

    private var privacySection: some View {
        MooLogCaptureSection(
            title: "隐私",
            systemImage: "hand.raised",
            subtitle: "数据安全与使用须知"
        ) {
            MooLogContentCard {
                VStack(alignment: .leading, spacing: MooLogLayout.compactSpacing) {
                    SettingsInfoRow(
                        systemImage: "lock.shield",
                        text: "工作区数据保存在您选择的本地 .mlg 文件中"
                    )
                    SettingsInfoRow(
                        systemImage: "exclamationmark.triangle",
                        text: "调用 LLM 前请确认内容可外传",
                        tint: .orange
                    )
                    Link(destination: privacyPolicyURL) {
                        HStack(alignment: .center, spacing: 10) {
                            Image(systemName: "doc.text")
                                .font(.body)
                                .foregroundStyle(.secondary)
                                .frame(width: 20)
                            Text("用户隐私政策")
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                            Spacer(minLength: 0)
                            Image(systemName: "arrow.up.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
    }

    private var helpSection: some View {
        MooLogCaptureSection(
            title: "帮助",
            systemImage: "questionmark.circle"
        ) {
            MooLogContentCard {
                Button {
                    dismiss()
                    Task { @MainActor in
                        try? await Task.sleep(for: .milliseconds(400))
                        OnboardingStore.requestShow()
                    }
                } label: {
                    Label("重新查看引导", systemImage: "book.pages")
                }
                .mooLogGlassButtonStyle()
            }
        }
    }

    private var versionFooter: some View {
        Text("MooLog Ai周报管理 版本 \(Self.appVersionDisplay)")
            .font(.caption)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.top, 4)
    }

    private static var appVersionDisplay: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "\(version) (\(build))"
    }

    private var apiKeyPlaceholder: String {
        if hasStoredKey && apiKeyInput.isEmpty {
            return "已配置（输入新 Key 可替换）"
        }
        return "API Key"
    }

    private var resolvedModel: String {
        if provider == .custom {
            return customModel.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        if modelSelection == customModelToken {
            return customModel.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return modelSelection
    }

    private var canSave: Bool {
        !resolvedModel.isEmpty && (provider != .custom || !baseURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private var canTestConnection: Bool {
        canSave && (hasStoredKey || !apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private func saveSettings() {
        var settings = LLMSettings.load()
        settings.provider = provider
        settings.baseURL = provider == .custom ? baseURL : provider.defaultBaseURL
        settings.model = resolvedModel

        let keyToSave: String? = {
            let trimmed = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty { return trimmed }
            if hasStoredKey { return nil }
            return ""
        }()

        settings.save(apiKey: keyToSave)

        if keyToSave == "" {
            hasStoredKey = false
        } else if keyToSave != nil {
            hasStoredKey = true
        }
        configuredProviders = LLMSettings.configuredProviders
        NotificationCenter.default.post(name: .llmSettingsDidChange, object: nil)
    }

    private func testConnection() async {
        isTestingConnection = true
        defer { isTestingConnection = false }

        var settings = LLMSettings.load()
        settings.provider = provider
        settings.baseURL = provider == .custom ? baseURL : provider.defaultBaseURL
        settings.model = resolvedModel

        let apiKey = apiKeyInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? (LLMSettings.storedAPIKey(for: provider) ?? "")
            : apiKeyInput

        guard !apiKey.isEmpty else {
            testResult = .failure("请先填写 API Key")
            return
        }

        do {
            try await LLMConnectionTester.test(settings: settings, apiKey: apiKey)
            testResult = .success("连接成功，模型可用")
        } catch let error as ConnectionError {
            testResult = .failure(error.localizedDescription)
        } catch {
            testResult = .failure(ConnectionError.message(for: error))
        }
    }
}

private struct SettingsFieldRow<Content: View>: View {
    let label: String
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 72, alignment: .leading)
            content()
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }
}

private struct SettingsInfoRow: View {
    let systemImage: String
    let text: String
    var tint: Color = .secondary

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: systemImage)
                .font(.body)
                .foregroundStyle(tint)
                .frame(width: 20)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
    }
}

private enum TestResult {
    case success(String)
    case failure(String)

    var message: String {
        switch self {
        case .success(let text), .failure(let text): text
        }
    }

    var icon: String {
        switch self {
        case .success: "checkmark.circle"
        case .failure: "xmark.circle"
        }
    }

    var color: Color {
        switch self {
        case .success: .green
        case .failure: .red
        }
    }
}

enum LLMConnectionTester {
    static func test(settings: LLMSettings, apiKey: String) async throws {
        let body: [String: Any] = [
            "model": settings.resolvedModel,
            "messages": [["role": "user", "content": "hi"]],
            "max_tokens": 1
        ]

        guard let url = URL(string: "\(settings.resolvedBaseURL)/chat/completions") else {
            throw ParserError.invalidConfiguration
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 30

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw ParserError.apiFailure
        }

        if !(200..<300).contains(http.statusCode), let message = parseAPIErrorMessage(from: data) {
            switch http.statusCode {
            case 401:
                throw ConnectionError.invalidAPIKey
            default:
                throw ConnectionError.apiMessage(message, statusCode: http.statusCode)
            }
        }

        switch http.statusCode {
        case 200..<300:
            return
        case 401:
            throw ConnectionError.invalidAPIKey
        default:
            throw ConnectionError.requestFailed(http.statusCode)
        }
    }

    private static func parseAPIErrorMessage(from data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            return nil
        }
        if let error = json["error"] as? [String: Any],
           let message = error["message"] as? String {
            return message
        }
        return json["message"] as? String
    }
}

enum ConnectionError: LocalizedError {
    case invalidAPIKey
    case requestFailed(Int)
    case apiMessage(String, statusCode: Int)
    case networkBlocked

    var errorDescription: String? {
        switch self {
        case .invalidAPIKey: "API Key 无效，请检查后重试"
        case .requestFailed(let code): "请求失败（HTTP \(code)），请检查 Base URL 与模型名称"
        case .apiMessage(let message, let code): "请求失败（HTTP \(code)）：\(message)"
        case .networkBlocked: "网络请求被系统拦截，请确认应用已授予网络访问权限后重新运行"
        }
    }

    static func message(for error: Error) -> String {
        if let connectionError = error as? ConnectionError {
            return connectionError.localizedDescription
        }
        if let urlError = error as? URLError {
            switch urlError.code {
            case .notConnectedToInternet, .networkConnectionLost:
                return "网络不可用，请检查网络连接"
            case .timedOut:
                return "连接超时，请稍后重试"
            default:
                break
            }
        }
        let nsError = error as NSError
        if nsError.domain == NSPOSIXErrorDomain && nsError.code == 1 {
            return ConnectionError.networkBlocked.localizedDescription
        }
        return error.localizedDescription
    }
}
