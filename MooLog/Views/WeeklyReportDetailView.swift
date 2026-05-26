//
//  WeeklyReportDetailView.swift
//  MooLog
//

import SwiftUI
import SwiftData
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

enum ReportTab: String, CaseIterable, Identifiable {
    case capture = "简报录入"
    case weeklyReport = "简报查看"

    var id: String { rawValue }
}

struct SourceMaterialRow: View {
    let source: SourceMaterial
    @State private var isHovered = false
    @State private var showingOriginal = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Label(source.sourceType.rawValue, systemImage: source.sourceType == .image ? "photo" : "doc.text")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                if canShowOriginal {
                    Button {
                        showingOriginal = true
                    } label: {
                        Label(originalButtonTitle, systemImage: originalButtonIcon)
                    }
                    .mooLogGlassButtonStyle()
                    .controlSize(.small)
                    .help(originalButtonHelp)
                }
                Text(source.createdAt, style: .time)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.tertiary)
            }

            HStack(spacing: 12) {
                if let date = source.documentDate {
                    Label(date.formatted(date: .numeric, time: .omitted), systemImage: "calendar")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let report = source.report {
                    Label(WeekHelper.weekDisplayTitle(for: report), systemImage: "calendar.badge.clock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text("OCR \(source.ocrStatus.rawValue)")
                    .font(.caption)
                    .foregroundStyle(ocrStatusColor)
                Text(source.llmProcessedStatus.rawValue)
                    .font(.caption)
                    .foregroundStyle(llmStatusColor)
            }

            if !source.llmSummary.isEmpty {
                Text(source.llmSummary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background {
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(.blue.opacity(0.08))
                    }
            }
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(isHovered ? Color.secondary.opacity(0.08) : Color.secondary.opacity(0.05))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(.quaternary.opacity(isHovered ? 0.8 : 0.4), lineWidth: 0.5)
        }
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { isHovered = $0 }
        .sheet(isPresented: $showingOriginal) {
            SourceMaterialOriginalPreview(source: source)
        }
    }

    private var canShowOriginal: Bool {
        switch source.sourceType {
        case .text: !source.rawContent.isEmpty
        case .image: source.imageData != nil
        }
    }

    private var originalButtonTitle: String {
        source.sourceType == .image ? "原图" : "原文"
    }

    private var originalButtonIcon: String {
        source.sourceType == .image ? "photo" : "doc.plaintext"
    }

    private var originalButtonHelp: String {
        source.sourceType == .image ? "查看上传的原始图片" : "查看粘贴的原始文字"
    }

    private var ocrStatusColor: Color {
        switch source.ocrStatus {
        case .done: .green
        case .processing, .pending: .orange
        case .failed: .red
        }
    }

    private var llmStatusColor: Color {
        switch source.llmProcessedStatus {
        case .done: .green
        case .processing, .pending: .orange
        case .failed: .red
        case .skipped: .secondary
        }
    }
}

struct SourceMaterialOriginalPreview: View {
    let source: SourceMaterial
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                switch source.sourceType {
                case .text:
                    ScrollView {
                        Text(source.rawContent)
                            .font(.body)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(20)
                    }
                case .image:
                    if let data = source.imageData {
                        ScrollView([.horizontal, .vertical]) {
                            SourceMaterialImageView(data: data)
                                .scaledToFit()
                                .frame(maxWidth: .infinity)
                                .padding(20)
                        }
                    } else {
                        ContentUnavailableView("无原图", systemImage: "photo")
                    }
                }
            }
            .navigationTitle(source.sourceType == .image ? "原图" : "原文")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
        .frame(minWidth: 520, minHeight: 400)
    }
}

private struct SourceMaterialImageView: View {
    let data: Data

    var body: some View {
#if canImport(AppKit)
        if let image = NSImage(data: data) {
            Image(nsImage: image)
                .resizable()
        } else {
            ContentUnavailableView("无法加载图片", systemImage: "photo")
        }
#elseif canImport(UIKit)
        if let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
        } else {
            ContentUnavailableView("无法加载图片", systemImage: "photo")
        }
#endif
    }
}

struct BeautifiedSourceContentView: View {
    let source: SourceMaterial
    @State private var showRawContent = false

    var body: some View {
        MooLogInteractiveCard {
            VStack(alignment: .leading, spacing: MooLogLayout.compactSpacing) {
                HStack(alignment: .firstTextBaseline) {
                    Label(source.sourceType.rawValue, systemImage: source.sourceType == .image ? "photo" : "doc.text")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Text(source.createdAt, style: .date)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.tertiary)
                }

                HStack(spacing: 6) {
                    if let date = source.documentDate {
                        MooLogStatusBadge(
                            text: date.formatted(date: .numeric, time: .omitted),
                            systemImage: "calendar",
                            tone: .neutral
                        )
                    }
                    if source.sourceType == .image {
                        MooLogStatusBadge(
                            text: "OCR \(source.ocrStatus.rawValue)",
                            tone: source.ocrStatus.badgeTone
                        )
                    }
                    MooLogStatusBadge(
                        text: source.llmProcessedStatus.rawValue,
                        tone: source.llmProcessedStatus.badgeTone
                    )
                }

                if !source.llmSummary.isEmpty {
                    Text(source.llmSummary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(.blue.opacity(0.08))
                        }
                }

                if !displayContent.isEmpty || canToggleRawContent {
                    Divider()
                        .opacity(0.5)
                }

                Group {
                    if displayContent.isEmpty {
                        Text("暂无内容")
                            .font(.body)
                            .foregroundStyle(.tertiary)
                    } else if showRawContent {
                        Text(displayContent)
                            .font(.body)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    } else {
                        AssistantMarkdownView(markdown: displayContent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }

                if canToggleRawContent {
                    Button(showRawContent ? "显示整理后" : "显示原文") {
                        showRawContent.toggle()
                    }
                    .mooLogGlassButtonStyle()
                    .controlSize(.small)
                }
            }
        }
    }

    private var displayContent: String {
        showRawContent ? source.rawContent : source.beautifiedDisplayContent
    }

    private var canToggleRawContent: Bool {
        !source.rawContent.isEmpty && source.rawContent != source.cleanedSummary
    }
}
