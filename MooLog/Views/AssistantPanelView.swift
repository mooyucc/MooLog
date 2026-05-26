//
//  AssistantPanelView.swift
//  MooLog
//

import SwiftUI
import SwiftData
#if os(iOS)
import UIKit
#endif

private enum AssistantPanelLayout {
    private static let widthKey = "assistant.panelWidth"

#if os(iOS)
    private static var isPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
#endif

    static var defaultWidth: CGFloat {
#if os(macOS)
        440
#elseif os(iOS)
        isPad ? 440 : 360
#else
        360
#endif
    }

    static var minWidth: CGFloat {
#if os(macOS)
        320
#elseif os(iOS)
        isPad ? 320 : 300
#else
        300
#endif
    }

    static var maxWidth: CGFloat {
#if os(macOS)
        900
#elseif os(iOS)
        isPad ? 1_100 : 520
#else
        520
#endif
    }

    static var storedWidth: CGFloat {
        let saved = UserDefaults.standard.double(forKey: widthKey)
        guard saved > 0 else { return defaultWidth }
        return clamp(CGFloat(saved))
    }

    static func save(_ width: CGFloat) {
        UserDefaults.standard.set(Double(clamp(width)), forKey: widthKey)
    }

    static func clamp(_ width: CGFloat, availableWidth: CGFloat? = nil, minContentWidth: CGFloat = 360) -> CGFloat {
        var upperBound = maxWidth
        if let availableWidth {
            upperBound = min(upperBound, max(minWidth, availableWidth - minContentWidth))
        }
        return min(max(width, minWidth), upperBound)
    }
}

struct AssistantSideBySideContainer<Content: View, Assistant: View>: View {
    @Binding var isPresented: Bool
    @Binding var panelWidth: CGFloat
    var minContentWidth: CGFloat = 360
    @ViewBuilder var content: () -> Content
    @ViewBuilder var assistant: () -> Assistant

    @State private var dragStartWidth: CGFloat?
    @State private var isResizing = false
    @State private var availableWidth: CGFloat = 0

    var body: some View {
        GeometryReader { proxy in
            HStack(spacing: 0) {
                content()
                    .frame(minWidth: minContentWidth, maxWidth: .infinity, maxHeight: .infinity)
                    .layoutPriority(1)

                if isPresented {
                    HStack(spacing: 0) {
                        resizeHandle
                        assistant()
                    }
                    .frame(width: clampedPanelWidth)
                    .frame(maxHeight: .infinity)
                    .background(.background)
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(.quaternary.opacity(0.4))
                            .frame(width: 0.5)
                    }
                }
            }
            .onAppear {
                availableWidth = proxy.size.width
                syncPanelWidth()
            }
            .onChange(of: proxy.size.width) { _, width in
                availableWidth = width
                syncPanelWidth()
            }
        }
        .animation(isResizing ? nil : .easeInOut(duration: 0.25), value: isPresented)
        .animation(nil, value: panelWidth)
    }

    private var clampedPanelWidth: CGFloat {
        AssistantPanelLayout.clamp(panelWidth, availableWidth: availableWidth, minContentWidth: minContentWidth)
    }

    private func syncPanelWidth() {
        let clamped = clampedPanelWidth
        guard abs(panelWidth - clamped) > 0.5 else { return }
        panelWidth = clamped
    }

    private var resizeHandle: some View {
        AssistantPanelResizeHandle(isActive: isResizing)
            .highPriorityGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { value in
                        if dragStartWidth == nil {
                            dragStartWidth = panelWidth
                            isResizing = true
                        }
                        guard let start = dragStartWidth else { return }
                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            panelWidth = AssistantPanelLayout.clamp(
                                start - value.translation.width,
                                availableWidth: availableWidth,
                                minContentWidth: minContentWidth
                            )
                        }
                    }
                    .onEnded { _ in
                        AssistantPanelLayout.save(panelWidth)
                        dragStartWidth = nil
                        isResizing = false
                    }
            )
    }
}

struct AssistantFloatingContainer<Content: View, Assistant: View>: View {
    @Binding var isPresented: Bool
    @Binding var panelWidth: CGFloat
    @ViewBuilder var content: () -> Content
    @ViewBuilder var assistant: () -> Assistant

    @State private var dragStartWidth: CGFloat?
    @State private var isResizing = false

    var body: some View {
        ZStack(alignment: .trailing) {
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)

            if isPresented {
                Color.black.opacity(0.08)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            isPresented = false
                        }
                    }
                    .transition(.opacity)

                HStack(spacing: 0) {
                    resizeHandle
                    assistant()
                }
                .frame(width: panelWidth)
                .frame(maxHeight: .infinity)
                .background(.background)
                .overlay(alignment: .leading) {
                    Rectangle()
                        .fill(.quaternary.opacity(0.4))
                        .frame(width: 0.5)
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .shadow(color: .black.opacity(0.12), radius: 20, x: -6, y: 0)
                .padding(.vertical, 8)
                .padding(.trailing, 8)
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .animation(isResizing ? nil : .easeInOut(duration: 0.25), value: isPresented)
        .animation(nil, value: panelWidth)
    }

    private var resizeHandle: some View {
        AssistantPanelResizeHandle(isActive: isResizing)
            .highPriorityGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .global)
                    .onChanged { value in
                        if dragStartWidth == nil {
                            dragStartWidth = panelWidth
                            isResizing = true
                        }
                        guard let start = dragStartWidth else { return }
                        var transaction = Transaction()
                        transaction.disablesAnimations = true
                        withTransaction(transaction) {
                            panelWidth = AssistantPanelLayout.clamp(start - value.translation.width)
                        }
                    }
                    .onEnded { _ in
                        AssistantPanelLayout.save(panelWidth)
                        dragStartWidth = nil
                        isResizing = false
                    }
            )
    }
}

private struct AssistantPanelResizeHandle: View {
    let isActive: Bool

    var body: some View {
        ZStack {
            Color.clear
            RoundedRectangle(cornerRadius: 1.5)
                .fill(isActive ? Color.accentColor.opacity(0.55) : Color.secondary.opacity(0.35))
                .frame(width: isActive ? 3 : 2)
                .padding(.vertical, 20)
        }
        .frame(width: 14)
        .contentShape(Rectangle())
#if os(macOS)
        .onContinuousHover { phase in
            switch phase {
            case .active:
                NSCursor.resizeLeftRight.push()
            case .ended:
                NSCursor.pop()
            }
        }
#endif
    }
}

private struct AssistantPresentationModifier<Assistant: View>: ViewModifier {
    @Binding var isPresented: Bool
    @ViewBuilder var assistant: () -> Assistant

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var panelWidth = AssistantPanelLayout.storedWidth

    func body(content: Content) -> some View {
        Group {
#if os(macOS)
            macOSLayout(content: content)
#else
            if horizontalSizeClass == .regular {
                AssistantSideBySideContainer(isPresented: $isPresented, panelWidth: $panelWidth) {
                    content
                } assistant: {
                    assistant()
                }
            } else {
                AssistantFloatingContainer(isPresented: $isPresented, panelWidth: $panelWidth) {
                    content
                } assistant: {
                    assistant()
                }
            }
#endif
        }
        .onChange(of: isPresented) { _, presented in
            if presented {
                panelWidth = AssistantPanelLayout.storedWidth
            } else {
                AssistantPanelLayout.save(panelWidth)
            }
        }
    }

#if os(macOS)
    /// 使用 HSplitView（底层 NSSplitView）提供可拖拽分隔条；`.inspector` 在嵌套 NavigationSplitView 中常无法调节宽度
    @ViewBuilder
    private func macOSLayout(content: Content) -> some View {
        // 始终使用 HSplitView，避免开关助手时在「HSplitView / 纯 content」间切换导致主内容视图重建、Tab 状态丢失
        HSplitView {
            content
                .frame(minWidth: 360, maxWidth: .infinity, maxHeight: .infinity)
                .layoutPriority(1)

            if isPresented {
                assistant()
                    .frame(
                        minWidth: AssistantPanelLayout.minWidth,
                        idealWidth: panelWidth,
                        maxWidth: AssistantPanelLayout.maxWidth,
                        maxHeight: .infinity
                    )
                    .background {
                        MacAssistantSplitWidthObserver(width: $panelWidth)
                    }
            }
        }
        .animation(nil, value: isPresented)
    }
#endif
}

extension View {
    func assistantPresentation<Assistant: View>(
        isPresented: Binding<Bool>,
        @ViewBuilder assistant: @escaping () -> Assistant
    ) -> some View {
        modifier(AssistantPresentationModifier(isPresented: isPresented, assistant: assistant))
    }
}

#if os(macOS)
import AppKit

private struct MacAssistantSplitWidthObserver: NSViewRepresentable {
    @Binding var width: CGFloat

    func makeNSView(context: Context) -> NSView {
        let view = NSView(frame: .zero)
        context.coordinator.observe(from: view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        context.coordinator.width = $width
        context.coordinator.observe(from: nsView)
    }

    static func dismantleNSView(_ nsView: NSView, coordinator: Coordinator) {
        coordinator.stopObserving()
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(width: $width)
    }

    final class Coordinator {
        var width: Binding<CGFloat>
        private weak var splitView: NSSplitView?
        private var resizeObserver: NSObjectProtocol?
        private var isApplyingInitialWidth = false

        init(width: Binding<CGFloat>) {
            self.width = width
        }

        func observe(from view: NSView) {
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                guard let splitView = view.enclosingSplitView else { return }
                guard self.splitView !== splitView else { return }

                self.stopObserving()
                self.splitView = splitView
                self.resizeObserver = NotificationCenter.default.addObserver(
                    forName: NSSplitView.didResizeSubviewsNotification,
                    object: splitView,
                    queue: .main
                ) { [weak self] _ in
                    self?.syncWidthFromSplitView()
                }
                self.applyInitialWidth(to: splitView)
            }
        }

        func stopObserving() {
            if let resizeObserver {
                NotificationCenter.default.removeObserver(resizeObserver)
                self.resizeObserver = nil
            }
            splitView = nil
        }

        private func applyInitialWidth(to splitView: NSSplitView, attempt: Int = 0) {
            guard splitView.subviews.count >= 2, attempt < 8 else { return }

            let totalWidth = splitView.frame.width
            guard totalWidth > 0 else {
                DispatchQueue.main.async { [weak self] in
                    guard let self, let splitView = self.splitView else { return }
                    self.applyInitialWidth(to: splitView, attempt: attempt + 1)
                }
                return
            }

            isApplyingInitialWidth = true
            defer { isApplyingInitialWidth = false }

            let desiredWidth = AssistantPanelLayout.clamp(width.wrappedValue)
            let minContentWidth: CGFloat = 360
            let availableAssistantWidth = max(AssistantPanelLayout.minWidth, totalWidth - minContentWidth)
            let assistantWidth = min(desiredWidth, availableAssistantWidth)
            splitView.setPosition(totalWidth - assistantWidth, ofDividerAt: 0)
            width.wrappedValue = assistantWidth
        }

        private func syncWidthFromSplitView() {
            guard !isApplyingInitialWidth else { return }
            guard let splitView, splitView.subviews.count >= 2 else { return }
            let measuredWidth = splitView.subviews[1].frame.width
            let clamped = AssistantPanelLayout.clamp(measuredWidth)
            guard abs(width.wrappedValue - clamped) > 0.5 else { return }
            width.wrappedValue = clamped
            AssistantPanelLayout.save(clamped)
        }
    }
}

private extension NSView {
    var enclosingSplitView: NSSplitView? {
        var current: NSView? = superview
        while let view = current {
            if let splitView = view as? NSSplitView {
                return splitView
            }
            current = view.superview
        }
        return nil
    }
}
#endif

struct AssistantPanelView: View {
    @Environment(\.modelContext) private var modelContext

    let project: Project
    let projectReports: [WeeklyReport]
    let activeReport: WeeklyReport?
    let previousReport: WeeklyReport?
    let onClose: () -> Void

    @State private var conversation: AssistantConversation?
    @State private var messages: [AssistantChatMessage] = []
    @State private var inputText = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var llmSettings = LLMSettings.load()
    @State private var copiedMessageID: UUID?
    @State private var appliedEditMessageIDs: Set<UUID> = []
    @State private var pendingApplyMessage: AssistantChatMessage?
    @State private var applyResultMessage: String?

    private var contextJSON: String {
        ProjectContextBuilder.jsonString(
            project: project,
            activeReport: activeReport,
            previousReport: previousReport,
            projectReports: projectReports
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            messageList
            inputBar
        }
        .background(.background)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(.quaternary.opacity(0.35))
                .frame(width: 0.5)
        }
        .onAppear {
            refreshSettings()
            loadConversation()
        }
        .onChange(of: project.id) { _, _ in
            resetForProjectChange()
        }
        .onReceive(NotificationCenter.default.publisher(for: .llmSettingsDidChange)) { _ in
            refreshSettings()
        }
        .alert("发送失败", isPresented: Binding(
            get: { errorMessage != nil },
            set: { if !$0 { errorMessage = nil } }
        )) {
            Button("好") { errorMessage = nil }
        } message: {
            Text(errorMessage ?? "")
        }
        .alert("应用到素材", isPresented: Binding(
            get: { pendingApplyMessage != nil },
            set: { if !$0 { pendingApplyMessage = nil } }
        )) {
            Button("取消", role: .cancel) {
                pendingApplyMessage = nil
            }
            Button("应用") {
                applyPendingEdits()
            }
        } message: {
            if let message = pendingApplyMessage {
                let edits = AssistantMaterialEditService.parse(message.content).edits
                Text("将把 \(edits.count) 条修正写入「简报查看」页的整理后内容。rawContent 原文不会被修改。")
            }
        }
        .alert("已更新素材", isPresented: Binding(
            get: { applyResultMessage != nil },
            set: { if !$0 { applyResultMessage = nil } }
        )) {
            Button("好") { applyResultMessage = nil }
        } message: {
            Text(applyResultMessage ?? "")
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.body.weight(.semibold))
                .foregroundStyle(Color.accentColor)
                .frame(width: 34, height: 34)
                .background(Color.accentColor.opacity(0.12), in: Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text("MooLog 助手")
                    .font(.headline)
                Text(project.name)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                if let activeReport {
                    MooLogStatusBadge(
                        text: WeekHelper.weekDisplayTitle(for: activeReport),
                        systemImage: "calendar",
                        tone: .neutral
                    )
                } else {
                    Text("暂无简报批次")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            MooLogGlassContainer(spacing: 8) {
                HStack(spacing: 8) {
                    Button {
                        clearConversation()
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                    }
                    .mooLogGlassButtonStyle()
                    .controlSize(.small)
                    .help("清空对话")

                    Button(action: onClose) {
                        Image(systemName: "xmark")
                    }
                    .mooLogGlassButtonStyle()
                    .controlSize(.small)
                    .help("关闭")
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(.background)
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    ForEach(messages) { message in
                        AssistantMessageBubble(
                            message: message,
                            displayContent: messageDisplayContent(for: message),
                            isCopied: copiedMessageID == message.id,
                            canRegenerate: canRegenerate(for: message),
                            canApplyEdits: canApplyEdits(for: message),
                            isEditsApplied: appliedEditMessageIDs.contains(message.id),
                            isLoading: isLoading,
                            onCopy: { copyMessage(message) },
                            onRegenerate: { regenerate(from: message) },
                            onApplyEdits: { pendingApplyMessage = message }
                        )
                        .id(message.id)
                    }

                    if isLoading {
                        HStack(spacing: 10) {
                            ProgressView()
                                .controlSize(.small)
                            Text("正在分析…")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .fill(Color.secondary.opacity(0.06))
                        }
                        .id("loading-indicator")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
            .background(Color.secondary.opacity(0.03))
            .onChange(of: messages.count) { _, _ in
                scrollToBottom(proxy: proxy)
            }
            .onChange(of: isLoading) { _, _ in
                scrollToBottom(proxy: proxy)
            }
        }
    }

    private var hasUserMessages: Bool {
        messages.contains { $0.role == .user }
    }

    private var inputGreeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        let timeGreeting: String
        switch hour {
        case 5..<12: timeGreeting = "早上好"
        case 12..<18: timeGreeting = "下午好"
        default: timeGreeting = "晚上好"
        }
        return "\(timeGreeting)，今天想整理哪部分简报？"
    }

    private var inputBar: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !llmSettings.isConfigured {
                MooLogBanner(
                    title: "LLM 未配置",
                    message: "请先在设置中配置 API Key 以使用助手",
                    style: .warning
                )
            }

            if !hasUserMessages {
                Text(inputGreeting)
                    .font(.title3.weight(.regular))
                    .foregroundStyle(.primary.opacity(0.88))
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
            }

            AssistantPromptInputBar(
                text: $inputText,
                isLoading: isLoading,
                isEnabled: llmSettings.isConfigured,
                onSend: { sendMessage(inputText) },
                onQuickAction: sendQuickAction
            )

            quickActionChips
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 16)
        .background {
            ZStack {
                Color.secondary.opacity(0.025)
                RadialGradient(
                    colors: [
                        Color.accentColor.opacity(0.07),
                        Color.clear
                    ],
                    center: .top,
                    startRadius: 0,
                    endRadius: 220
                )
            }
        }
        .animation(.easeOut(duration: 0.25), value: hasUserMessages)
    }

    private var quickActionChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(AssistantQuickAction.defaults) { action in
                    Button {
                        sendQuickAction(action)
                    } label: {
                        Label(action.title, systemImage: action.icon)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background {
                                Capsule(style: .continuous)
                                    .fill(.background)
                                    .shadow(color: .black.opacity(0.04), radius: 6, y: 2)
                            }
                            .overlay {
                                Capsule(style: .continuous)
                                    .strokeBorder(.quaternary.opacity(0.45), lineWidth: 0.5)
                            }
                    }
                    .buttonStyle(.plain)
                    .disabled(isLoading || !llmSettings.isConfigured)
                }
            }
            .padding(.horizontal, 2)
        }
    }

    private func refreshSettings() {
        llmSettings = LLMSettings.load()
    }

    private func resetForProjectChange() {
        inputText = ""
        errorMessage = nil
        isLoading = false
        copiedMessageID = nil
        appliedEditMessageIDs = []
        pendingApplyMessage = nil
        applyResultMessage = nil
        loadConversation()
    }

    private func loadConversation() {
        let stored = AssistantConversationService.ensure(for: project, context: modelContext)
        conversation = stored
        reloadMessages()

        if messages.isEmpty {
            seedWelcome()
        } else {
            refreshWelcomeIfNeeded()
        }
    }

    private func reloadMessages() {
        guard let conversation else {
            messages = []
            return
        }
        messages = AssistantConversationService
            .sortedMessages(in: conversation)
            .map(\.uiMessage)
    }

    private func persistMessage(role: AssistantChatRole, content: String) {
        guard let conversation else { return }
        AssistantConversationService.appendMessage(
            to: conversation,
            role: role,
            content: content,
            context: modelContext
        )
        reloadMessages()
    }

    private func makeWelcomeContent() -> String {
        let latestReport = WeekHelper.latestReport(in: projectReports)
        return AssistantChatService.welcomeMessage(
            projectName: project.name,
            latestReport: latestReport,
            totalWeekCount: projectReports.count
        )
    }

    private func seedWelcome() {
        persistMessage(role: .assistant, content: makeWelcomeContent())
    }

    private func refreshWelcomeIfNeeded() {
        guard !hasUserMessages, let conversation else { return }
        guard let firstRecord = AssistantConversationService.sortedMessages(in: conversation).first,
              firstRecord.role == .assistant else { return }

        let content = makeWelcomeContent()
        guard firstRecord.content != content else { return }

        AssistantConversationService.updateMessageContent(
            recordID: firstRecord.id,
            in: conversation,
            content: content,
            context: modelContext
        )
        reloadMessages()
    }

    private func clearConversation() {
        guard let conversation else { return }
        AssistantConversationService.clear(conversation: conversation, context: modelContext)
        reloadMessages()
        seedWelcome()
    }

    private func messageDisplayContent(for message: AssistantChatMessage) -> String {
        if message.role == .user {
            return AssistantQuickActionMessage.displayText(for: message.content)
        }
        return AssistantMaterialEditService.displayText(from: message.content)
    }

    private func sendQuickAction(_ action: AssistantQuickAction) {
        guard !isLoading else { return }

        inputText = ""
        errorMessage = nil
        persistMessage(role: .user, content: AssistantQuickActionMessage.encoded(actionID: action.id))

        let historyBeforeCurrent = messages.dropLast()
        let projectID = project.id
        isLoading = true
        Task {
            do {
                let reply = try await AssistantChatService.sendMessage(
                    userMessage: action.prompt,
                    history: Array(historyBeforeCurrent),
                    contextJSON: contextJSON,
                    settings: llmSettings
                )
                await MainActor.run {
                    guard project.id == projectID else { return }
                    persistMessage(role: .assistant, content: reply)
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    guard project.id == projectID else { return }
                    isLoading = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func sendMessage(_ rawText: String) {
        let text = rawText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isLoading else { return }

        inputText = ""
        errorMessage = nil
        persistMessage(role: .user, content: text)

        let historyBeforeCurrent = messages.dropLast()
        let projectID = project.id

        isLoading = true
        Task {
            do {
                let reply = try await AssistantChatService.sendMessage(
                    userMessage: text,
                    history: Array(historyBeforeCurrent),
                    contextJSON: contextJSON,
                    settings: llmSettings
                )
                await MainActor.run {
                    guard project.id == projectID else { return }
                    persistMessage(role: .assistant, content: reply)
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    guard project.id == projectID else { return }
                    isLoading = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation(.easeOut(duration: 0.2)) {
            if isLoading {
                proxy.scrollTo("loading-indicator", anchor: .bottom)
            } else if let last = messages.last {
                proxy.scrollTo(last.id, anchor: .bottom)
            }
        }
    }

    private func canRegenerate(for message: AssistantChatMessage) -> Bool {
        guard message.role == .assistant, !message.isSystemNotice else { return false }
        guard let index = messages.firstIndex(where: { $0.id == message.id }), index > 0 else { return false }
        return messages[..<index].contains(where: { $0.role == .user })
    }

    private func canApplyEdits(for message: AssistantChatMessage) -> Bool {
        guard message.role == .assistant, !message.isSystemNotice else { return false }
        guard !appliedEditMessageIDs.contains(message.id) else { return false }
        return !AssistantMaterialEditService.parse(message.content).edits.isEmpty
    }

    private func applyPendingEdits() {
        guard let message = pendingApplyMessage else { return }
        let edits = AssistantMaterialEditService.parse(message.content).edits
        pendingApplyMessage = nil

        let result = AssistantMaterialEditService.apply(edits: edits, context: modelContext)
        if result.appliedCount > 0 {
            appliedEditMessageIDs.insert(message.id)
        }

        if result.appliedCount > 0 {
            applyResultMessage = "已成功更新 \(result.appliedCount) 条素材的整理后内容。"
        } else {
            applyResultMessage = result.messages.first ?? "没有可应用的修改。"
        }
    }

    private func copyMessage(_ message: AssistantChatMessage) {
        ClipboardHelper.copy(messageDisplayContent(for: message))
        copiedMessageID = message.id
        Task {
            try? await Task.sleep(for: .seconds(2))
            await MainActor.run {
                if copiedMessageID == message.id {
                    copiedMessageID = nil
                }
            }
        }
    }

    private func deletePersistedMessages(from messageID: UUID) {
        guard let conversation else { return }
        AssistantConversationService.deleteMessages(
            from: messageID,
            in: conversation,
            context: modelContext
        )
        reloadMessages()
    }

    private func regenerate(from assistantMessage: AssistantChatMessage) {
        guard !isLoading, canRegenerate(for: assistantMessage) else { return }
        guard let assistantIndex = messages.firstIndex(where: { $0.id == assistantMessage.id }) else { return }
        guard let userIndex = messages[..<assistantIndex].lastIndex(where: { $0.role == .user }) else { return }

        let userText = AssistantQuickActionMessage.llmMessage(from: messages[userIndex].content)
        let historyForLLM = Array(messages.prefix(userIndex))

        errorMessage = nil
        deletePersistedMessages(from: assistantMessage.id)

        let projectID = project.id
        isLoading = true
        Task {
            do {
                let reply = try await AssistantChatService.sendMessage(
                    userMessage: userText,
                    history: historyForLLM,
                    contextJSON: contextJSON,
                    settings: llmSettings
                )
                await MainActor.run {
                    guard project.id == projectID else { return }
                    persistMessage(role: .assistant, content: reply)
                    isLoading = false
                }
            } catch {
                await MainActor.run {
                    guard project.id == projectID else { return }
                    isLoading = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

private struct AssistantPromptInputBar: View {
    @Binding var text: String
    let isLoading: Bool
    let isEnabled: Bool
    let onSend: () -> Void
    let onQuickAction: (AssistantQuickAction) -> Void

    @FocusState private var isFocused: Bool

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSend: Bool {
        isEnabled && !isLoading && !trimmedText.isEmpty
    }

    private var usesMultilineLayout: Bool {
        text.contains(where: \.isNewline) || text.count > 40
    }

    var body: some View {
        HStack(alignment: usesMultilineLayout ? .bottom : .center, spacing: 10) {
            quickActionMenu

            TextField("问问 MooLog 助手", text: $text, axis: .vertical)
                .lineLimit(1...5)
                .textFieldStyle(.plain)
                .focused($isFocused)
                .disabled(isLoading || !isEnabled)
                .frame(minHeight: 32)
                .onSubmit(sendIfPossible)

            sendButton
        }
        .padding(.leading, 12)
        .padding(.trailing, 10)
        .padding(.vertical, 10)
        .background(pillBackground)
    }

    private var quickActionMenu: some View {
        Menu {
            ForEach(AssistantQuickAction.defaults) { action in
                Button {
                    onQuickAction(action)
                } label: {
                    Label(action.title, systemImage: action.icon)
                }
            }
        } label: {
            Image(systemName: "plus")
                .font(.title3.weight(.light))
                .foregroundStyle(.secondary)
                .frame(width: 32, height: 32)
                .contentShape(Circle())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .disabled(isLoading || !isEnabled)
        .accessibilityLabel("快捷指令")
    }

    private var sendButton: some View {
        Button(action: sendIfPossible) {
            Group {
                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                } else if canSend {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 28))
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(.white, Color.accentColor)
                } else {
                    Image(systemName: "mic")
                        .font(.body.weight(.light))
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(width: 32, height: 32)
        }
        .buttonStyle(.plain)
        .disabled(!canSend)
        .accessibilityLabel(canSend ? "发送" : "语音输入不可用")
    }

    private var pillBackground: some View {
        RoundedRectangle(cornerRadius: 26, style: .continuous)
            .fill(.background)
            .shadow(color: .black.opacity(isFocused ? 0.1 : 0.06), radius: isFocused ? 18 : 14, x: 0, y: 4)
            .overlay {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .strokeBorder(
                        isFocused ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.12),
                        lineWidth: isFocused ? 1 : 0.5
                    )
            }
            .animation(.easeOut(duration: 0.18), value: isFocused)
    }

    private func sendIfPossible() {
        guard canSend else { return }
        onSend()
    }
}

private struct AssistantMessageBubble: View {
    let message: AssistantChatMessage
    let displayContent: String
    let isCopied: Bool
    let canRegenerate: Bool
    let canApplyEdits: Bool
    let isEditsApplied: Bool
    let isLoading: Bool
    let onCopy: () -> Void
    let onRegenerate: () -> Void
    let onApplyEdits: () -> Void

    var body: some View {
        HStack(alignment: .top) {
            if message.role == .user { Spacer(minLength: 24) }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 8) {
                Group {
                    if message.role == .assistant {
                        AssistantMarkdownView(markdown: displayContent)
                    } else {
                        Text(displayContent)
                            .font(.body)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(bubbleBackground)
                .overlay(bubbleBorder)

                if message.role == .assistant {
                    AssistantMessageActionBar(
                        content: displayContent,
                        isCopied: isCopied,
                        canRegenerate: canRegenerate,
                        canApplyEdits: canApplyEdits,
                        isEditsApplied: isEditsApplied,
                        isLoading: isLoading,
                        onCopy: onCopy,
                        onRegenerate: onRegenerate,
                        onApplyEdits: onApplyEdits
                    )
                }

                Text(message.createdAt, style: .time)
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
            .frame(maxWidth: message.role == .user ? 320 : .infinity, alignment: message.role == .user ? .trailing : .leading)

            if message.role == .assistant { Spacer(minLength: 0) }
        }
    }

    @ViewBuilder
    private var bubbleBackground: some View {
        RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
            .fill(message.role == .user ? Color.accentColor.opacity(0.12) : Color.secondary.opacity(0.06))
    }

    @ViewBuilder
    private var bubbleBorder: some View {
        if message.role == .user {
            RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
                .strokeBorder(Color.accentColor.opacity(0.18), lineWidth: 0.5)
        } else {
            RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
                .strokeBorder(.quaternary.opacity(0.5), lineWidth: 0.5)
        }
    }
}

private struct AssistantMessageActionBar: View {
    let content: String
    let isCopied: Bool
    let canRegenerate: Bool
    let canApplyEdits: Bool
    let isEditsApplied: Bool
    let isLoading: Bool
    let onCopy: () -> Void
    let onRegenerate: () -> Void
    let onApplyEdits: () -> Void

    var body: some View {
        MooLogGlassContainer(spacing: 6) {
            HStack(spacing: 6) {
                actionButton(
                    title: isCopied ? "已复制" : "复制",
                    icon: isCopied ? "checkmark" : "doc.on.doc",
                    action: onCopy
                )

                if canApplyEdits {
                    actionButton(
                        title: "应用到素材",
                        icon: "square.and.arrow.down",
                        action: onApplyEdits,
                        disabled: isLoading
                    )
                } else if isEditsApplied {
                    MooLogStatusBadge(text: "已应用", systemImage: "checkmark.circle.fill", tone: .success)
                }

                if canRegenerate {
                    actionButton(
                        title: "重新生成",
                        icon: "arrow.clockwise",
                        action: onRegenerate,
                        disabled: isLoading
                    )
                }

                ShareLink(item: content) {
                    Label("分享", systemImage: "square.and.arrow.up")
                        .font(.caption)
                }
                .mooLogGlassButtonStyle()
                .controlSize(.small)
            }
        }
    }

    private func actionButton(
        title: String,
        icon: String,
        action: @escaping () -> Void,
        disabled: Bool = false
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption)
        }
        .mooLogGlassButtonStyle()
        .controlSize(.small)
        .disabled(disabled)
    }
}

private enum ClipboardHelper {
    static func copy(_ text: String) {
#if os(macOS)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
#else
        UIPasteboard.general.string = text
#endif
    }
}

#if os(macOS)
import AppKit
#else
import UIKit
#endif
