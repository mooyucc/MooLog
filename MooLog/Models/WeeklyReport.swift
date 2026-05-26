//
//  WeeklyReport.swift
//  MooLog
//

import Foundation
import SwiftData

@Model
final class WeeklyReport {
    var id: UUID = UUID()
    var weekLabel: String
    var year: Int
    var weekOfYear: Int
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \SourceMaterial.report)
    var sources: [SourceMaterial]

    var project: Project?

    init(
        weekLabel: String,
        year: Int,
        weekOfYear: Int,
        createdAt: Date = .now,
        id: UUID = UUID()
    ) {
        self.id = id
        self.weekLabel = weekLabel
        self.year = year
        self.weekOfYear = weekOfYear
        self.createdAt = createdAt
        self.sources = []
    }
}
