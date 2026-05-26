//
//  ReportAssignmentService.swift
//  MooLog
//

import Foundation
import SwiftData

enum ReportAssignmentService {
    static func findOrCreateReport(
        for date: Date,
        in project: Project,
        context: ModelContext
    ) -> WeeklyReport {
        let info = WeekHelper.weekInfo(for: date)
        if let existing = project.reports.first(where: { $0.weekLabel == info.label }) {
            return existing
        }

        let report = WeeklyReport(
            weekLabel: info.label,
            year: info.year,
            weekOfYear: info.week
        )
        report.project = project
        context.insert(report)
        return report
    }

    static func assign(_ source: SourceMaterial, to project: Project, context: ModelContext) {
        let date = source.documentDate ?? Date()
        let report = findOrCreateReport(for: date, in: project, context: context)
        source.report = report
    }

    static func reassignIfNeeded(_ source: SourceMaterial, in project: Project, context: ModelContext) {
        guard let date = source.documentDate else { return }
        let report = findOrCreateReport(for: date, in: project, context: context)
        if source.report?.weekLabel != report.weekLabel {
            source.report = report
        }
    }
}
