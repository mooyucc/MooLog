//
//  SourceMaterial.swift
//  MooLog
//

import Foundation
import SwiftData

@Model
final class SourceMaterial {
    var id: UUID = UUID()
    var sourceTypeRaw: String
    var rawContent: String = ""
    var cleanedSummary: String = ""
    var llmSummary: String = ""
    var documentDate: Date?
    @Attribute(.externalStorage) var imageData: Data?
    var ocrStatusRaw: String
    var llmProcessedStatusRaw: String = LLMProcessedStatus.skipped.rawValue
    var createdAt: Date

    var report: WeeklyReport?

    init(
        sourceType: SourceType,
        rawContent: String = "",
        cleanedSummary: String = "",
        llmSummary: String = "",
        documentDate: Date? = nil,
        imageData: Data? = nil,
        ocrStatus: OCRStatus = .pending,
        llmProcessedStatus: LLMProcessedStatus = .pending,
        createdAt: Date = .now,
        id: UUID = UUID()
    ) {
        self.id = id
        self.sourceTypeRaw = sourceType.rawValue
        self.rawContent = rawContent
        self.cleanedSummary = cleanedSummary
        self.llmSummary = llmSummary
        self.documentDate = documentDate
        self.imageData = imageData
        self.ocrStatusRaw = ocrStatus.rawValue
        self.llmProcessedStatusRaw = llmProcessedStatus.rawValue
        self.createdAt = createdAt
    }

    var sourceType: SourceType {
        get { SourceType(rawValue: sourceTypeRaw) ?? .text }
        set { sourceTypeRaw = newValue.rawValue }
    }

    var ocrStatus: OCRStatus {
        get { OCRStatus(rawValue: ocrStatusRaw) ?? .pending }
        set { ocrStatusRaw = newValue.rawValue }
    }

    var llmProcessedStatus: LLMProcessedStatus {
        get { LLMProcessedStatus(rawValue: llmProcessedStatusRaw) ?? .pending }
        set { llmProcessedStatusRaw = newValue.rawValue }
    }

    /// 简报查看 Tab 展示用：优先 LLM 整理结果，否则回退原文
    var beautifiedDisplayContent: String {
        if !cleanedSummary.isEmpty { return cleanedSummary }
        return rawContent
    }
}
