//
//  ProjectPackageStore.swift
//  MooLog
//

import Foundation
import SwiftData

struct ProjectFileRecord: Codable, Equatable {
    let id: UUID
    var name: String
    var createdAt: Date
    var sortOrder: Int
}

struct WorkspaceIndexEntry: Codable, Equatable {
    let id: UUID
    var sortOrder: Int
}

struct WorkspaceIndexFile: Codable, Equatable {
    var version: Int = 2
    var projects: [WorkspaceIndexEntry]
}

struct WeeklyReportFileRecord: Codable, Equatable {
    let id: UUID
    var weekLabel: String
    var year: Int
    var weekOfYear: Int
    var createdAt: Date
}

struct SourceMaterialFileRecord: Codable, Equatable {
    let id: UUID
    var sourceType: String
    var llmSummary: String
    var documentDate: Date?
    var ocrStatus: String
    var llmProcessedStatus: String
    var createdAt: Date
    var imageFilename: String?
}

struct AssistantMessageFileRecord: Codable, Equatable {
    let id: UUID
    var role: String
    var content: String
    var createdAt: Date
}

struct AssistantConversationFileRecord: Codable, Equatable {
    var createdAt: Date
    var updatedAt: Date
    var messages: [AssistantMessageFileRecord]
}

enum ProjectPackageStore {
    static func normalizedPackageURL(_ url: URL) -> URL {
        let ext = url.pathExtension.lowercased()
        if ext == MooLogPackageType.fileExtension || ext == MooLogPackageType.legacyFileExtension {
            return url
        }
        return url.appendingPathExtension(MooLogPackageType.fileExtension)
    }

    static func isValidPackage(at url: URL) -> Bool {
        let packageURL = normalizedPackageURL(url)
        if FileManager.default.fileExists(atPath: packageURL.appendingPathComponent("index.json").path) {
            return true
        }
        return isLegacySingleProjectPackage(at: packageURL)
    }

    static func save(projects: [Project], to packageURL: URL) throws {
        let url = normalizedPackageURL(packageURL)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)

        let sortedProjects = projects.sorted { $0.sortOrder < $1.sortOrder }
        let index = WorkspaceIndexFile(
            projects: sortedProjects.map { WorkspaceIndexEntry(id: $0.id, sortOrder: $0.sortOrder) }
        )
        try writeJSON(index, to: url.appendingPathComponent("index.json"))

        let validProjectIDs = Set(sortedProjects.map(\.id))
        for project in sortedProjects {
            try saveProject(project, packageURL: url)
        }

        try cleanupWorkspace(packageURL: url, validProjectIDs: validProjectIDs)
        try removeLegacyRootFiles(at: url)
    }

    static func load(from packageURL: URL, into context: ModelContext) throws -> [Project] {
        let url = normalizedPackageURL(packageURL)
        guard isValidPackage(at: url) else {
            throw ProjectPackageError.invalidPackage
        }

        if isLegacySingleProjectPackage(at: url) {
            let project = try loadProject(from: url, into: context)
            try context.save()
            return [project]
        }

        let index = try readJSON(WorkspaceIndexFile.self, from: url.appendingPathComponent("index.json"))
        var loadedProjects: [Project] = []

        for entry in index.projects.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            let projectRoot = projectDirectory(packageURL: url, projectID: entry.id)
            guard FileManager.default.fileExists(atPath: projectRoot.path) else { continue }
            let project = try loadProject(from: projectRoot, into: context)
            loadedProjects.append(project)
        }

        if loadedProjects.isEmpty {
            let projectsRoot = projectsRoot(packageURL: url)
            if FileManager.default.fileExists(atPath: projectsRoot.path) {
                let directories = try FileManager.default.contentsOfDirectory(
                    at: projectsRoot,
                    includingPropertiesForKeys: [.isDirectoryKey]
                )
                for directory in directories where isDirectory(directory) {
                    guard let projectID = UUID(uuidString: directory.lastPathComponent) else { continue }
                    let project = try loadProject(from: directory, into: context)
                    project.sortOrder = loadedProjects.count
                    loadedProjects.append(project)
                    _ = projectID
                }
            }
        }

        try context.save()
        return loadedProjects.sorted { $0.sortOrder < $1.sortOrder }
    }

    private static func saveProject(_ project: Project, packageURL: URL) throws {
        let projectRoot = projectDirectory(packageURL: packageURL, projectID: project.id)
        try FileManager.default.createDirectory(at: projectRoot, withIntermediateDirectories: true)

        try writeJSON(
            ProjectFileRecord(
                id: project.id,
                name: project.name,
                createdAt: project.createdAt,
                sortOrder: project.sortOrder
            ),
            to: projectRoot.appendingPathComponent("project.json")
        )

        var validWeekLabels = Set<String>()
        var validMaterialIDsByWeek: [String: Set<UUID>] = [:]

        for report in project.reports {
            validWeekLabels.insert(report.weekLabel)
            try writeWeeklyReport(report, projectRoot: projectRoot)

            var materialIDs = Set<UUID>()
            for source in report.sources {
                materialIDs.insert(source.id)
                try writeSourceMaterial(source, report: report, projectRoot: projectRoot)
            }
            validMaterialIDsByWeek[report.weekLabel] = materialIDs
        }

        try cleanupProject(
            projectRoot: projectRoot,
            validWeekLabels: validWeekLabels,
            validMaterialIDsByWeek: validMaterialIDsByWeek
        )

        if let conversation = project.assistantConversation {
            let messages = AssistantConversationService.sortedMessages(in: conversation).map {
                AssistantMessageFileRecord(
                    id: $0.id,
                    role: $0.role.rawValue,
                    content: $0.content,
                    createdAt: $0.createdAt
                )
            }
            try writeJSON(
                AssistantConversationFileRecord(
                    createdAt: conversation.createdAt,
                    updatedAt: conversation.updatedAt,
                    messages: messages
                ),
                to: projectRoot.appendingPathComponent("assistant.json")
            )
        } else {
            try? FileManager.default.removeItem(at: projectRoot.appendingPathComponent("assistant.json"))
        }
    }

    private static func loadProject(from projectRoot: URL, into context: ModelContext) throws -> Project {
        let projectRecord = try readJSON(
            ProjectFileRecord.self,
            from: projectRoot.appendingPathComponent("project.json")
        )

        let project = Project(
            name: projectRecord.name,
            createdAt: projectRecord.createdAt,
            sortOrder: projectRecord.sortOrder,
            id: projectRecord.id
        )
        context.insert(project)

        let weeksRoot = projectRoot.appendingPathComponent("weeks", isDirectory: true)
        if FileManager.default.fileExists(atPath: weeksRoot.path) {
            let weekDirectories = try FileManager.default.contentsOfDirectory(
                at: weeksRoot,
                includingPropertiesForKeys: [.isDirectoryKey]
            )

            for weekDirectory in weekDirectories where isDirectory(weekDirectory) {
                let weekRecord = try readJSON(
                    WeeklyReportFileRecord.self,
                    from: weekDirectory.appendingPathComponent("week.json")
                )

                let report = WeeklyReport(
                    weekLabel: weekRecord.weekLabel,
                    year: weekRecord.year,
                    weekOfYear: weekRecord.weekOfYear,
                    createdAt: weekRecord.createdAt,
                    id: weekRecord.id
                )
                report.project = project
                context.insert(report)

                let materialsRoot = weekDirectory.appendingPathComponent("materials", isDirectory: true)
                guard FileManager.default.fileExists(atPath: materialsRoot.path) else { continue }

                let materialDirectories = try FileManager.default.contentsOfDirectory(
                    at: materialsRoot,
                    includingPropertiesForKeys: [.isDirectoryKey]
                )

                for materialDirectory in materialDirectories where isDirectory(materialDirectory) {
                    let meta = try readJSON(
                        SourceMaterialFileRecord.self,
                        from: materialDirectory.appendingPathComponent("meta.json")
                    )
                    let (rawContent, cleanedSummary) = loadMaterialText(from: materialDirectory)
                    let imageData = loadImageData(from: materialDirectory, filename: meta.imageFilename)

                    let source = SourceMaterial(
                        sourceType: SourceType(rawValue: meta.sourceType) ?? .text,
                        rawContent: rawContent,
                        cleanedSummary: cleanedSummary,
                        llmSummary: meta.llmSummary,
                        documentDate: meta.documentDate,
                        imageData: imageData,
                        ocrStatus: OCRStatus(rawValue: meta.ocrStatus) ?? .pending,
                        llmProcessedStatus: LLMProcessedStatus(rawValue: meta.llmProcessedStatus) ?? .skipped,
                        createdAt: meta.createdAt,
                        id: meta.id
                    )
                    source.report = report
                    context.insert(source)
                }
            }
        }

        let assistantURL = projectRoot.appendingPathComponent("assistant.json")
        if FileManager.default.fileExists(atPath: assistantURL.path) {
            let record = try readJSON(AssistantConversationFileRecord.self, from: assistantURL)
            let conversation = AssistantConversation(createdAt: record.createdAt, updatedAt: record.updatedAt)
            conversation.project = project
            project.assistantConversation = conversation
            context.insert(conversation)

            for message in record.messages {
                let chatRecord = AssistantChatRecord(
                    id: message.id,
                    role: AssistantChatRole(rawValue: message.role) ?? .assistant,
                    content: message.content,
                    createdAt: message.createdAt
                )
                chatRecord.conversation = conversation
                conversation.messages.append(chatRecord)
                context.insert(chatRecord)
            }
        }

        return project
    }

    private static func isLegacySingleProjectPackage(at url: URL) -> Bool {
        FileManager.default.fileExists(atPath: url.appendingPathComponent("project.json").path)
            && !FileManager.default.fileExists(atPath: url.appendingPathComponent("index.json").path)
    }

    private static func projectsRoot(packageURL: URL) -> URL {
        packageURL.appendingPathComponent("projects", isDirectory: true)
    }

    private static func projectDirectory(packageURL: URL, projectID: UUID) -> URL {
        projectsRoot(packageURL: packageURL).appendingPathComponent(projectID.uuidString, isDirectory: true)
    }

    private static func cleanupWorkspace(packageURL: URL, validProjectIDs: Set<UUID>) throws {
        let root = projectsRoot(packageURL: packageURL)
        guard FileManager.default.fileExists(atPath: root.path) else { return }

        let directories = try FileManager.default.contentsOfDirectory(
            at: root,
            includingPropertiesForKeys: nil
        )

        for directory in directories {
            guard let projectID = UUID(uuidString: directory.lastPathComponent),
                  validProjectIDs.contains(projectID) else {
                try FileManager.default.removeItem(at: directory)
                continue
            }
        }
    }

    private static func removeLegacyRootFiles(at packageURL: URL) throws {
        let legacyPaths = [
            packageURL.appendingPathComponent("project.json"),
            packageURL.appendingPathComponent("assistant.json"),
            packageURL.appendingPathComponent("weeks", isDirectory: true),
        ]
        for path in legacyPaths where FileManager.default.fileExists(atPath: path.path) {
            try FileManager.default.removeItem(at: path)
        }
    }

    private static func writeWeeklyReport(_ report: WeeklyReport, projectRoot: URL) throws {
        let directory = weekDirectory(projectRoot: projectRoot, weekLabel: report.weekLabel)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try writeJSON(
            WeeklyReportFileRecord(
                id: report.id,
                weekLabel: report.weekLabel,
                year: report.year,
                weekOfYear: report.weekOfYear,
                createdAt: report.createdAt
            ),
            to: directory.appendingPathComponent("week.json")
        )
    }

    private static func writeSourceMaterial(
        _ source: SourceMaterial,
        report: WeeklyReport,
        projectRoot: URL
    ) throws {
        let directory = materialDirectory(
            projectRoot: projectRoot,
            weekLabel: report.weekLabel,
            materialID: source.id
        )
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        let storedImageFilename = suggestedImageFilename(for: source.imageData)
        try writeJSON(
            SourceMaterialFileRecord(
                id: source.id,
                sourceType: source.sourceType.rawValue,
                llmSummary: source.llmSummary,
                documentDate: source.documentDate,
                ocrStatus: source.ocrStatus.rawValue,
                llmProcessedStatus: source.llmProcessedStatus.rawValue,
                createdAt: source.createdAt,
                imageFilename: storedImageFilename
            ),
            to: directory.appendingPathComponent("meta.json")
        )

        let content = source.cleanedSummary.isEmpty ? source.rawContent : source.cleanedSummary
        if !content.isEmpty {
            try content.write(to: directory.appendingPathComponent("content.md"), atomically: true, encoding: .utf8)
        } else {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent("content.md"))
        }

        if !source.rawContent.isEmpty, source.rawContent != content {
            try source.rawContent.write(to: directory.appendingPathComponent("raw.txt"), atomically: true, encoding: .utf8)
        } else {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent("raw.txt"))
        }

        let imageURL = directory.appendingPathComponent(imageFilename(for: source.imageData))
        if let imageData = source.imageData {
            try imageData.write(to: imageURL, options: .atomic)
            removeOtherImageFiles(in: directory, keeping: imageURL.lastPathComponent)
        } else {
            removeOtherImageFiles(in: directory, keeping: nil)
        }
    }

    private static func cleanupProject(
        projectRoot: URL,
        validWeekLabels: Set<String>,
        validMaterialIDsByWeek: [String: Set<UUID>]
    ) throws {
        let weeksRoot = projectRoot.appendingPathComponent("weeks", isDirectory: true)
        guard FileManager.default.fileExists(atPath: weeksRoot.path) else { return }

        let weekDirectories = try FileManager.default.contentsOfDirectory(
            at: weeksRoot,
            includingPropertiesForKeys: nil
        )

        for weekDirectory in weekDirectories {
            let weekLabel = weekDirectory.lastPathComponent
            guard validWeekLabels.contains(weekLabel) else {
                try FileManager.default.removeItem(at: weekDirectory)
                continue
            }

            let materialsRoot = weekDirectory.appendingPathComponent("materials", isDirectory: true)
            guard FileManager.default.fileExists(atPath: materialsRoot.path) else { continue }

            let validMaterialIDs = validMaterialIDsByWeek[weekLabel] ?? []
            let materialDirectories = try FileManager.default.contentsOfDirectory(
                at: materialsRoot,
                includingPropertiesForKeys: nil
            )

            for materialDirectory in materialDirectories {
                guard let materialID = UUID(uuidString: materialDirectory.lastPathComponent),
                      validMaterialIDs.contains(materialID) else {
                    try FileManager.default.removeItem(at: materialDirectory)
                    continue
                }
            }
        }
    }

    private static func weekDirectory(projectRoot: URL, weekLabel: String) -> URL {
        projectRoot
            .appendingPathComponent("weeks", isDirectory: true)
            .appendingPathComponent(sanitizePathComponent(weekLabel), isDirectory: true)
    }

    private static func materialDirectory(projectRoot: URL, weekLabel: String, materialID: UUID) -> URL {
        weekDirectory(projectRoot: projectRoot, weekLabel: weekLabel)
            .appendingPathComponent("materials", isDirectory: true)
            .appendingPathComponent(materialID.uuidString, isDirectory: true)
    }

    private static func loadMaterialText(from directory: URL) -> (rawContent: String, cleanedSummary: String) {
        let rawURL = directory.appendingPathComponent("raw.txt")
        let contentURL = directory.appendingPathComponent("content.md")

        let rawText = (try? String(contentsOf: rawURL, encoding: .utf8)) ?? ""
        let contentText = (try? String(contentsOf: contentURL, encoding: .utf8)) ?? ""

        if rawText.isEmpty {
            return (contentText, "")
        }
        if contentText.isEmpty {
            return (rawText, "")
        }
        return (rawText, contentText)
    }

    private static func loadImageData(from directory: URL, filename: String?) -> Data? {
        if let filename {
            let url = directory.appendingPathComponent(filename)
            if let data = try? Data(contentsOf: url) {
                return data
            }
        }

        for name in ["image.jpg", "image.png", "image.gif", "image.webp", "image.bin"] {
            let url = directory.appendingPathComponent(name)
            if let data = try? Data(contentsOf: url) {
                return data
            }
        }
        return nil
    }

    private static func readJSON<T: Decodable>(_ type: T.Type, from url: URL) throws -> T {
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(type, from: data)
    }

    private static func writeJSON<T: Encodable>(_ value: T, to url: URL) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(value)
        try data.write(to: url, options: .atomic)
    }

    private static func sanitizePathComponent(_ value: String) -> String {
        value.replacingOccurrences(of: "/", with: "-")
    }

    private static func suggestedImageFilename(for data: Data?) -> String? {
        guard data != nil else { return nil }
        return imageFilename(for: data)
    }

    private static func imageFilename(for data: Data?) -> String {
        guard let data else { return "image.bin" }
        if data.starts(with: [0xFF, 0xD8, 0xFF]) { return "image.jpg" }
        if data.starts(with: [0x89, 0x50, 0x4E, 0x47]) { return "image.png" }
        if data.starts(with: [0x47, 0x49, 0x46]) { return "image.gif" }
        if data.count > 12,
           data[8...11].elementsEqual([0x57, 0x45, 0x42, 0x50]) {
            return "image.webp"
        }
        return "image.bin"
    }

    private static func removeOtherImageFiles(in directory: URL, keeping filename: String?) {
        let imageNames = ["image.jpg", "image.png", "image.gif", "image.webp", "image.bin"]
        for name in imageNames where name != filename {
            try? FileManager.default.removeItem(at: directory.appendingPathComponent(name))
        }
    }

    private static func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
    }
}

enum ProjectPackageError: LocalizedError {
    case invalidPackage
    case saveCancelled
    case openCancelled

    var errorDescription: String? {
        switch self {
        case .invalidPackage: "所选文件不是有效的 MooLog 工作区"
        case .saveCancelled: "已取消保存"
        case .openCancelled: "已取消打开"
        }
    }
}
