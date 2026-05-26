//
//  MooLogWorkspaceToolbar.swift
//  MooLog
//

import SwiftUI

enum MooLogWorkspaceToolbar {
#if os(iOS)
    @ToolbarContentBuilder
    static func sidebarLeading(
        llmConfigured: Bool,
        onAddProject: @escaping () -> Void,
        onShowSettings: @escaping () -> Void,
        onToggleSidebar: @escaping () -> Void
    ) -> some ToolbarContent {
        ToolbarItemGroup(placement: .topBarLeading) {
            Button(action: onAddProject) {
                Label("新建项目", systemImage: "plus")
            }

            settingsButton(llmConfigured: llmConfigured, action: onShowSettings)

            Button(action: onToggleSidebar) {
                Label("项目列表", systemImage: "sidebar.left")
            }
        }
    }

    @ToolbarContentBuilder
    static func workspaceTrailing(
        onSave: @escaping () -> Void,
        onClose: @escaping () -> Void,
        onAssistant: (() -> Void)? = nil
    ) -> some ToolbarContent {
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button(action: onSave) {
                Label("存储", systemImage: "square.and.arrow.down")
            }

            Button(action: onClose) {
                Label("关闭", systemImage: "xmark.circle")
            }

            if let onAssistant {
                Button(action: onAssistant) {
                    Label("助手", systemImage: "sparkles")
                }
            }
        }
    }
#endif

    @ViewBuilder
    static func settingsButton(llmConfigured: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label("设置", systemImage: "gearshape")
        }
        .overlay(alignment: .topTrailing) {
            if llmConfigured {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)
                    .offset(x: 4, y: -4)
            }
        }
    }
}
