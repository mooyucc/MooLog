//
//  ProjectDocumentController.swift
//  MooLog
//

import Foundation
import SwiftData

extension Notification.Name {
    static let documentCommandNew = Notification.Name("documentCommandNew")
    static let documentCommandOpen = Notification.Name("documentCommandOpen")
    static let documentCommandSave = Notification.Name("documentCommandSave")
    static let documentCommandSaveAs = Notification.Name("documentCommandSaveAs")
    static let documentCommandClose = Notification.Name("documentCommandClose")
    static let documentOpenURL = Notification.Name("documentOpenURL")
}

@Observable
@MainActor
final class ProjectDocumentController {
    static let shared = ProjectDocumentController()

    private(set) var packageURL: URL?
    private(set) var isWorkspaceOpen = false
    private(set) var isDirty = false
    private var securityScopedURL: URL?

    var hasOpenWorkspace: Bool { isWorkspaceOpen }

    var windowTitle: String {
        let name = packageURL?.deletingPathExtension().lastPathComponent ?? "未命名工作区"
        return isDirty ? "\(name) — 已修改" : name
    }

    var subtitle: String {
        if let packageURL {
            return packageURL.path(percentEncoded: false)
        }
        return "未存储"
    }

    func markDirty() {
        guard isWorkspaceOpen else { return }
        isDirty = true
    }

    func newWorkspace(context: ModelContext) {
        closeWorkspace(context: context, force: true)
        isWorkspaceOpen = true
        packageURL = nil
        isDirty = false
    }

    func openDocument(at url: URL, context: ModelContext) throws -> [Project] {
        closeWorkspace(context: context, force: true)

        let packageURL = resolveAccessiblePackageURL(from: url)
        beginAccessing(packageURL)
        guard ProjectPackageStore.isValidPackage(at: packageURL) else {
            stopAccessing()
            throw ProjectPackageError.invalidPackage
        }

        let projects = try ProjectPackageStore.load(from: packageURL, into: context)
        self.packageURL = packageURL
        isWorkspaceOpen = true
        isDirty = false
        return projects
    }

    @discardableResult
    func saveDocument(context: ModelContext) throws -> Bool {
        guard isWorkspaceOpen else { return false }
        let projects = try fetchProjects(context: context)

        if let packageURL {
            try ProjectPackageStore.save(projects: projects, to: packageURL)
            isDirty = false
            return true
        }

        return try saveDocumentAs(context: context)
    }

    @discardableResult
    func saveDocumentAs(context: ModelContext) throws -> Bool {
        guard isWorkspaceOpen else { return false }
        let projects = try fetchProjects(context: context)

#if os(macOS)
        let defaultName = packageURL?.deletingPathExtension().lastPathComponent ?? "MooLog 工作区"
        guard let pickedURL = DocumentFilePanel.pickSaveURL(defaultName: defaultName) else {
            throw ProjectPackageError.saveCancelled
        }

        let normalized = ProjectPackageStore.normalizedPackageURL(pickedURL)
        stopAccessing()
        beginAccessing(normalized)
        try ProjectPackageStore.save(projects: projects, to: normalized)
        packageURL = normalized
        isDirty = false
        return true
#else
        throw ProjectPackageError.saveCancelled
#endif
    }

    func closeWorkspace(context: ModelContext, force: Bool) {
        deleteAllProjects(context: context)
        stopAccessing()
        packageURL = nil
        isWorkspaceOpen = false
        isDirty = false

        if !force {
            // caller handles confirmation before calling with force
        }
    }

    func requestOpen(context: ModelContext) throws -> [Project] {
#if os(macOS)
        guard let url = DocumentFilePanel.pickOpenURL() else {
            throw ProjectPackageError.openCancelled
        }
        return try openDocument(at: url, context: context)
#else
        throw ProjectPackageError.openCancelled
#endif
    }

    private func fetchProjects(context: ModelContext) throws -> [Project] {
        let descriptor = FetchDescriptor<Project>(sortBy: [SortDescriptor(\.sortOrder)])
        return try context.fetch(descriptor)
    }

    private func deleteAllProjects(context: ModelContext) {
        guard let projects = try? context.fetch(FetchDescriptor<Project>()) else { return }
        for project in projects {
            context.delete(project)
        }
        try? context.save()
    }

    /// iOS 通过文件选择器返回的 URL 需先开启安全域访问，才能读取包内 `index.json` 等内容。
    private func resolveAccessiblePackageURL(from url: URL) -> URL {
        let candidates = [ProjectPackageStore.normalizedPackageURL(url), url]
            .reduce(into: [URL]()) { result, candidate in
                if !result.contains(where: { $0.path == candidate.path }) {
                    result.append(candidate)
                }
            }

        for candidate in candidates {
            let didAccess = candidate.startAccessingSecurityScopedResource()
            defer {
                if didAccess {
                    candidate.stopAccessingSecurityScopedResource()
                }
            }
            if ProjectPackageStore.isValidPackage(at: candidate) {
                return candidate
            }
        }

        return candidates[0]
    }

    private func beginAccessing(_ url: URL) {
        stopAccessing()
        if url.startAccessingSecurityScopedResource() {
            securityScopedURL = url
        }
    }

    private func stopAccessing() {
        securityScopedURL?.stopAccessingSecurityScopedResource()
        securityScopedURL = nil
    }
}
