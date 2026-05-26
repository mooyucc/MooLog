//
//  CaptureSectionView.swift
//  MooLog
//

import SwiftUI
import SwiftData
import PhotosUI
import UniformTypeIdentifiers

struct CaptureSectionView: View {
    @Environment(\.modelContext) private var modelContext

    @Bindable var project: Project
    var onReportAssigned: ((WeeklyReport) -> Void)?

    @State private var pastedText = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var isProcessingOCR = false
    @State private var ocrError: String?
    @State private var llmSettings = LLMSettings.load()

    private var canSaveText: Bool {
        !pastedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: MooLogLayout.sectionSpacing) {
            textPasteSection
            imageSection
            llmStatusSection
        }
        .onChange(of: selectedPhoto) { _, newItem in
            guard let newItem else { return }
            Task { await loadPhoto(newItem) }
        }
        .onAppear {
            refreshLLMSettings()
        }
        .onReceive(NotificationCenter.default.publisher(for: .llmSettingsDidChange)) { _ in
            refreshLLMSettings()
        }
        .alert("OCR 失败", isPresented: Binding(
            get: { ocrError != nil },
            set: { if !$0 { ocrError = nil } }
        )) {
            Button("好") { ocrError = nil }
        } message: {
            Text(ocrError ?? "")
        }
    }

    private var textPasteSection: some View {
        MooLogCaptureSection(
            title: "文本粘贴",
            systemImage: "doc.text",
            subtitle: "粘贴会议记录、聊天记录或文档片段"
        ) {
            MooLogContentCard {
                VStack(alignment: .leading, spacing: MooLogLayout.compactSpacing) {
                    TextEditor(text: $pastedText)
                        .font(.body)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 140)

                    Divider()

                    HStack(alignment: .center, spacing: 12) {
                        Label("素材将按文档日期自动归入对应简报批次", systemImage: "calendar.badge.clock")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button("清空") {
                            pastedText = ""
                        }
                        .mooLogGlassButtonStyle()
                        .disabled(pastedText.isEmpty)

                        Button("保存文本素材") {
                            saveTextSource()
                        }
                        .mooLogGlassProminentButtonStyle()
                        .disabled(!canSaveText)
                    }
                }
            }
        }
    }

    private var imageSection: some View {
        MooLogCaptureSection(
            title: "图片 / 截图",
            systemImage: "photo.on.rectangle.angled",
            subtitle: "上传截图后自动 OCR 识别文字"
        ) {
            VStack(alignment: .leading, spacing: MooLogLayout.compactSpacing) {
                MooLogGlassContainer(spacing: 12) {
                    HStack(spacing: 12) {
                        PhotosPicker(selection: $selectedPhoto, matching: .images) {
                            Label("从相册选择", systemImage: "photo.on.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                        .mooLogGlassButtonStyle()
                        .disabled(isProcessingOCR)

#if os(macOS)
                        Button {
                            pickImageFromFiles()
                        } label: {
                            Label("从文件选择", systemImage: "folder")
                                .frame(maxWidth: .infinity)
                        }
                        .mooLogGlassButtonStyle()
                        .disabled(isProcessingOCR)
#endif
                    }
                }

                if isProcessingOCR {
                    HStack(spacing: 10) {
                        ProgressView()
                            .controlSize(.small)
                        Text("正在 OCR 识别…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 4)
                }
            }
        }
    }

    @ViewBuilder
    private var llmStatusSection: some View {
        if llmSettings.isConfigured {
            MooLogBanner(
                title: "LLM 自动整理已启用",
                message: "采集时自动整理文本 · \(llmSettings.configurationLabel)",
                badge: "已配置",
                style: .success
            )
        } else {
            MooLogBanner(
                title: "LLM 整理未配置",
                message: "请在设置中配置 API Key 以启用自动整理",
                style: .warning
            )
        }
    }

    private func refreshLLMSettings() {
        llmSettings = LLMSettings.load()
    }

    private func saveTextSource() {
        let content = pastedText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !content.isEmpty else { return }

        let source = SourceMaterial(
            sourceType: .text,
            rawContent: content,
            ocrStatus: .done,
            llmProcessedStatus: llmSettings.isConfigured ? .pending : .skipped
        )
        source.documentDate = DateExtractionHelper.extract(from: content)
        modelContext.insert(source)
        ReportAssignmentService.assign(source, to: project, context: modelContext)
        if let report = source.report {
            onReportAssigned?(report)
        }
        pastedText = ""

        if llmSettings.isConfigured {
            Task { await processWithLLM(source) }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem) async {
        isProcessingOCR = true
        defer { isProcessingOCR = false }

        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                ocrError = "无法读取图片"
                return
            }
            try await processImage(data)
        } catch {
            ocrError = error.localizedDescription
        }
    }

#if os(macOS)
    private func pickImageFromFiles() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }

        Task {
            isProcessingOCR = true
            defer { isProcessingOCR = false }
            do {
                let data = try Data(contentsOf: url)
                try await processImage(data)
            } catch {
                ocrError = error.localizedDescription
            }
        }
    }
#endif

    private func processImage(_ data: Data) async throws {
        let source = SourceMaterial(
            sourceType: .image,
            imageData: data,
            ocrStatus: .processing,
            llmProcessedStatus: llmSettings.isConfigured ? .pending : .skipped
        )
        modelContext.insert(source)
        ReportAssignmentService.assign(source, to: project, context: modelContext)

        do {
            let text = try await OCRService.recognizeText(from: data)
            source.rawContent = text
            source.ocrStatus = .done
            source.documentDate = DateExtractionHelper.extract(from: text)
            ReportAssignmentService.reassignIfNeeded(source, in: project, context: modelContext)
            if let report = source.report {
                onReportAssigned?(report)
            }

            if llmSettings.isConfigured {
                await processWithLLM(source)
            }
        } catch {
            source.ocrStatus = .failed
            throw error
        }
    }

    @MainActor
    private func processWithLLM(_ source: SourceMaterial) async {
        source.llmProcessedStatus = .processing
        do {
            let result = try await CaptureProcessingService.process(
                rawContent: source.rawContent
            )
            source.cleanedSummary = result.cleanedText
            source.llmSummary = result.summary
            source.documentDate = result.documentDate ?? source.documentDate
            source.llmProcessedStatus = .done
            ReportAssignmentService.reassignIfNeeded(source, in: project, context: modelContext)
            if let report = source.report {
                onReportAssigned?(report)
            }
        } catch {
            source.llmProcessedStatus = .failed
        }
    }
}

#if os(macOS)
import AppKit
#endif
