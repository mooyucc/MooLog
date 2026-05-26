//
//  WelcomeView.swift
//  MooLog
//

import SwiftUI

struct WelcomeView: View {
    var onNewWorkspace: () -> Void
    var onOpenWorkspace: () -> Void
    var onShowSettings: () -> Void

    var body: some View {
        VStack(spacing: 28) {
            Spacer()

            VStack(spacing: 12) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.system(size: 56))
                    .foregroundStyle(.tint)

                Text("MooLog")
                    .font(.largeTitle.bold())

                Text("打开本地 .mlg 工作区文件，可包含多个项目。")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)
            }

            VStack(spacing: 12) {
                Button(action: onNewWorkspace) {
                    Label("新建工作区", systemImage: "doc.badge.plus")
                        .frame(minWidth: 220)
                }
                .mooLogGlassProminentButtonStyle()
                .controlSize(.large)

                Button(action: onOpenWorkspace) {
                    Label("打开工作区…", systemImage: "folder")
                        .frame(minWidth: 220)
                }
                .mooLogGlassButtonStyle()
                .controlSize(.large)
            }

            Spacer()

            Button(action: onShowSettings) {
                Label("设置", systemImage: "gearshape")
            }
            .mooLogGlassButtonStyle()
            .padding(.bottom, 24)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
