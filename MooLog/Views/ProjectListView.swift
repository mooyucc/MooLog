//
//  ProjectListView.swift
//  MooLog
//

import SwiftUI
import SwiftData

struct ProjectListView: View {
    @Environment(\.modelContext) private var modelContext
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#endif
    @Query(sort: \Project.sortOrder) private var projects: [Project]
    @Binding var selectedProject: Project?
    @Binding var columnVisibility: NavigationSplitViewVisibility
    var llmConfigured: Bool
    var onAddProject: () -> Void
    var onShowSettings: () -> Void
    var onSave: () -> Void
    var onClose: () -> Void
    @State private var projectToRename: Project?
    @State private var renameText = ""
    @State private var projectToDelete: Project?

    var body: some View {
        List(selection: $selectedProject) {
            Section("项目") {
                ForEach(projects) { project in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(project.name)
                            .font(.headline)
                        Text("\(project.reports.count) 份简报")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .contentShape(Rectangle())
                    .tag(project)
                    .contextMenu {
                        Button {
                            beginRename(project)
                        } label: {
                            Label("重命名", systemImage: "pencil")
                        }

                        if let index = projects.firstIndex(where: { $0.persistentModelID == project.persistentModelID }) {
                            Button {
                                moveProject(at: index, direction: -1)
                            } label: {
                                Label("上移", systemImage: "arrow.up")
                            }
                            .disabled(index == 0)

                            Button {
                                moveProject(at: index, direction: 1)
                            } label: {
                                Label("下移", systemImage: "arrow.down")
                            }
                            .disabled(index == projects.count - 1)
                        }

                        Divider()

                        Button(role: .destructive) {
                            projectToDelete = project
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
                .onMove(perform: moveProjects)
                .onDelete(perform: confirmDeleteProjects)
            }
        }
        .listStyle(.sidebar)
        .mooLogAppStoreSidebarBackground()
        .navigationTitle("MooLog")
        .toolbar {
#if os(iOS)
            if horizontalSizeClass == .regular, columnVisibility != .detailOnly {
                MooLogWorkspaceToolbar.sidebarLeading(
                    llmConfigured: llmConfigured,
                    onAddProject: onAddProject,
                    onShowSettings: onShowSettings,
                    onToggleSidebar: hideProjectSidebar
                )
            } else if horizontalSizeClass == .compact {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: onAddProject) {
                        Label("新建项目", systemImage: "plus")
                    }
                }
                ToolbarItem(placement: .automatic) {
                    MooLogWorkspaceToolbar.settingsButton(
                        llmConfigured: llmConfigured,
                        action: onShowSettings
                    )
                }
                MooLogWorkspaceToolbar.workspaceTrailing(
                    onSave: onSave,
                    onClose: onClose
                )
            }
#else
            ToolbarItem(placement: .primaryAction) {
                Button(action: onAddProject) {
                    Label("新建项目", systemImage: "plus")
                }
            }
            ToolbarItem(placement: .automatic) {
                MooLogWorkspaceToolbar.settingsButton(
                    llmConfigured: llmConfigured,
                    action: onShowSettings
                )
            }
#endif
        }
        .alert("重命名项目", isPresented: renameAlertPresented) {
            TextField("项目名称", text: $renameText)
            Button("取消", role: .cancel) {
                projectToRename = nil
            }
            Button("保存") {
                saveRename()
            }
            .disabled(renameText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }
        .alert("删除项目？", isPresented: deleteAlertPresented) {
            Button("取消", role: .cancel) {
                projectToDelete = nil
            }
            Button("删除", role: .destructive) {
                if let project = projectToDelete {
                    deleteProject(project)
                }
                projectToDelete = nil
            }
        } message: {
            if let project = projectToDelete {
                Text("将永久删除「\(project.name)」及其所有批次与素材，此操作无法撤销。")
            }
        }
        .onAppear {
            normalizeSortOrdersIfNeeded()
        }
    }

    private func hideProjectSidebar() {
        withAnimation {
            columnVisibility = .detailOnly
        }
    }

    private var renameAlertPresented: Binding<Bool> {
        Binding(
            get: { projectToRename != nil },
            set: { if !$0 { projectToRename = nil } }
        )
    }

    private var deleteAlertPresented: Binding<Bool> {
        Binding(
            get: { projectToDelete != nil },
            set: { if !$0 { projectToDelete = nil } }
        )
    }

    private func normalizeSortOrdersIfNeeded() {
        guard projects.count > 1 else { return }
        let uniqueOrders = Set(projects.map(\.sortOrder))
        guard uniqueOrders.count < projects.count else { return }

        let sortedByCreation = projects.sorted { $0.createdAt > $1.createdAt }
        for (index, project) in sortedByCreation.enumerated() {
            project.sortOrder = index
        }
    }

    private func beginRename(_ project: Project) {
        projectToRename = project
        renameText = project.name
    }

    private func saveRename() {
        let name = renameText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty, let project = projectToRename else { return }
        project.name = name
        projectToRename = nil
    }

    private func confirmDeleteProjects(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        projectToDelete = projects[index]
    }

    private func deleteProject(_ project: Project) {
        if selectedProject?.persistentModelID == project.persistentModelID {
            selectedProject = nil
        }
        modelContext.delete(project)

        let remaining = projects
            .filter { $0.persistentModelID != project.persistentModelID }
            .sorted { $0.sortOrder < $1.sortOrder }
        for (index, item) in remaining.enumerated() {
            item.sortOrder = index
        }
    }

    private func moveProjects(from source: IndexSet, to destination: Int) {
        var ordered = projects
        ordered.move(fromOffsets: source, toOffset: destination)
        for (index, project) in ordered.enumerated() {
            project.sortOrder = index
        }
    }

    private func moveProject(at index: Int, direction: Int) {
        let targetIndex = index + direction
        guard projects.indices.contains(targetIndex) else { return }
        moveProjects(from: IndexSet(integer: index), to: targetIndex > index ? targetIndex + 1 : targetIndex)
    }
}
