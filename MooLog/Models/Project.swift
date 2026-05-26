//
//  Project.swift
//  MooLog
//

import Foundation
import SwiftData

@Model
final class Project {
    var id: UUID = UUID()
    var name: String
    var createdAt: Date
    var sortOrder: Int

    @Relationship(deleteRule: .cascade, inverse: \WeeklyReport.project)
    var reports: [WeeklyReport]

    @Relationship(deleteRule: .cascade, inverse: \AssistantConversation.project)
    var assistantConversation: AssistantConversation?

    init(name: String, createdAt: Date = .now, sortOrder: Int = 0, id: UUID = UUID()) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.sortOrder = sortOrder
        self.reports = []
    }

    var totalSourceCount: Int {
        reports.reduce(0) { $0 + $1.sources.count }
    }
}
