//
//  ProjectContextBuilder.swift
//  MooLog
//

import Foundation
import SwiftData

struct ProjectAnalysisContext: Codable {
    let projectName: String
    let activeWeek: WeekContext?
    let previousWeek: WeekContext?
    let availableWeeks: [WeekContext]
    /// 当前选定批次的整理后素材
    let activeWeekMaterials: [SourceMaterialContextItem]
    /// 全部历史简报素材，按时间从旧到新
    let allMaterialsByWeek: [WeeklyMaterialBatch]
}

struct WeekContext: Codable {
    let weekLabel: String
    let displayTitle: String
    let sourceCount: Int
}

struct SourceMaterialContextItem: Codable {
    let materialId: String
    let weekLabel: String
    let displayWeek: String
    let sourceType: String
    let documentDate: String?
    let summary: String
    let beautifiedContent: String
    let rawContent: String
}

struct WeeklyMaterialBatch: Codable {
    let weekLabel: String
    let displayTitle: String
    let materials: [SourceMaterialContextItem]
}

enum ProjectContextBuilder {
    private static let maxContentLength = 12_000

    static func build(
        project: Project,
        activeReport: WeeklyReport?,
        previousReport: WeeklyReport?,
        projectReports: [WeeklyReport] = []
    ) -> ProjectAnalysisContext {
        let sortedReports = WeekHelper.sortedReports(projectReports)
        let availableWeeks = sortedReports.map { weekContext(from: $0) }
        let allMaterialsByWeek = materialBatches(from: sortedReports)

        let activeWeekMaterials: [SourceMaterialContextItem] = {
            guard let activeReport else { return [] }
            return materialSnapshots(from: activeReport, truncateContent: false)
        }()

        return ProjectAnalysisContext(
            projectName: project.name,
            activeWeek: activeReport.map { weekContext(from: $0) },
            previousWeek: previousReport.map { weekContext(from: $0) },
            availableWeeks: availableWeeks,
            activeWeekMaterials: activeWeekMaterials,
            allMaterialsByWeek: allMaterialsByWeek
        )
    }

    static func jsonString(
        project: Project,
        activeReport: WeeklyReport?,
        previousReport: WeeklyReport?,
        projectReports: [WeeklyReport] = []
    ) -> String {
        let context = build(
            project: project,
            activeReport: activeReport,
            previousReport: previousReport,
            projectReports: projectReports
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let data = try? encoder.encode(context),
              let json = String(data: data, encoding: .utf8) else {
            return "{}"
        }
        return json
    }

    private static func weekContext(from report: WeeklyReport) -> WeekContext {
        WeekContext(
            weekLabel: report.weekLabel,
            displayTitle: WeekHelper.weekDisplayTitle(for: report),
            sourceCount: report.sources.count
        )
    }

    private static func materialBatches(from sortedReports: [WeeklyReport]) -> [WeeklyMaterialBatch] {
        sortedReports
            .reversed()
            .map { report in
                WeeklyMaterialBatch(
                    weekLabel: report.weekLabel,
                    displayTitle: WeekHelper.weekDisplayTitle(for: report),
                    materials: materialSnapshots(from: report, truncateContent: true)
                )
            }
            .filter { !$0.materials.isEmpty }
    }

    private static func materialSnapshots(from report: WeeklyReport, truncateContent: Bool) -> [SourceMaterialContextItem] {
        report.sources
            .sorted { $0.createdAt > $1.createdAt }
            .map { source in
                let content = source.beautifiedDisplayContent
                let raw = source.rawContent
                return SourceMaterialContextItem(
                    materialId: SourceMaterialIDCodec.encode(source.persistentModelID),
                    weekLabel: report.weekLabel,
                    displayWeek: WeekHelper.weekDisplayTitle(for: report),
                    sourceType: source.sourceType.rawValue,
                    documentDate: source.documentDate.map { WeekHelper.chineseFullDate(from: $0) },
                    summary: source.llmSummary,
                    beautifiedContent: truncateContent ? truncate(content) : content,
                    rawContent: truncateContent ? truncate(raw) : raw
                )
            }
            .filter { !$0.beautifiedContent.isEmpty || !$0.summary.isEmpty }
    }

    private static func truncate(_ text: String, limit: Int = maxContentLength) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > limit else { return trimmed }
        let index = trimmed.index(trimmed.startIndex, offsetBy: limit)
        return String(trimmed[..<index]) + "…"
    }
}
