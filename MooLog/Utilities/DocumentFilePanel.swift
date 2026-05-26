//
//  DocumentFilePanel.swift
//  MooLog
//

import Foundation
import UniformTypeIdentifiers

enum DocumentFilePanel {
#if os(macOS)
    static func pickOpenURL() -> URL? {
        let panel = NSOpenPanel()
        panel.title = "打开 MooLog 工作区"
        panel.message = "选择 .mlg 工作区文件（可包含多个项目）"
        panel.canChooseDirectories = true
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.allowedContentTypes = [.mooLogProject, .folder]
        return panel.runModal() == .OK ? panel.url : nil
    }

    static func pickSaveURL(defaultName: String) -> URL? {
        let panel = NSSavePanel()
        panel.title = "存储 MooLog 工作区"
        panel.message = "选择保存位置（将保存文件内全部项目）"
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = defaultName
        panel.allowedContentTypes = [.mooLogProject]
        panel.isExtensionHidden = false
        return panel.runModal() == .OK ? panel.url : nil
    }

    static func revealInFinder(_ url: URL) {
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }
#endif
}

#if os(macOS)
import AppKit
#endif
