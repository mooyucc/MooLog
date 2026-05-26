//
//  ContentView.swift
//  MooLog
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

struct ContentView: View {
    @Environment(\.modelContext) private var modelContext
#if os(iOS)
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
#endif
    @Query(sort: \Project.sortOrder) private var projects: [Project]
    @State private var documentController = ProjectDocumentController.shared
    @State private var selectedProject: Project?
    @State private var columnVisibility: NavigationSplitViewVisibility = .all
    @State private var showingSettings = false
    @State private var showingAddProject = false
    @State private var newProjectName = ""
    @State private var llmSettings = LLMSettings.load()
    @State private var showingOnboarding = false
    @State private var showingCloseConfirmation = false
    @State private var showingOpenImporter = false
    @State private var alertMessage: String?
    @State private var isAssistantPresented = false
    @State private var assistantActiveReport: WeeklyReport?
    @State private var assistantPreviousReport: WeeklyReport?

    var body: some View {
        Group {
            if documentController.hasOpenWorkspace {
                workspaceView
            } else {
                WelcomeView(
                    onNewWorkspace: {
                        documentController.newWorkspace(context: modelContext)
                    },
                    onOpenWorkspace: {
                        performOpen()
                    },
                    onShowSettings: {
                        showingSettings = true
                    }
                )
            }
        }
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
#if os(macOS)
        .sheet(isPresented: $showingOnboarding) {
            OnboardingView(
                onConfigureAPIKey: completeOnboardingAndOpenSettings,
                onSkip: completeOnboarding
            )
        }
#else
        .fullScreenCover(isPresented: $showingOnboarding) {
            OnboardingView(
                onConfigureAPIKey: completeOnboardingAndOpenSettings,
                onSkip: completeOnboarding
            )
        }
#endif
        .alert("是否存储更改？", isPresented: $showingCloseConfirmation) {
            Button("不存储", role: .destructive) {
                documentController.closeWorkspace(context: modelContext, force: true)
                selectedProject = nil
            }
            Button("取消", role: .cancel) {}
            Button("存储") {
                performSaveAndClose()
            }
        } message: {
            Text("关闭前是否将更改保存到磁盘？")
        }
        .alert("提示", isPresented: alertPresented) {
            Button("好") { alertMessage = nil }
        } message: {
            Text(alertMessage ?? "")
        }
#if !os(macOS)
        .fileImporter(
            isPresented: $showingOpenImporter,
            allowedContentTypes: [.mooLogProject, .folder],
            allowsMultipleSelection: false
        ) { result in
            handleOpenImporterResult(result)
        }
#endif
        .onReceive(NotificationCenter.default.publisher(for: ModelContext.didSave)) { _ in
            documentController.markDirty()
        }
        .onReceive(NotificationCenter.default.publisher(for: .documentCommandNew)) { _ in
            documentController.newWorkspace(context: modelContext)
            selectedProject = nil
        }
        .onReceive(NotificationCenter.default.publisher(for: .documentCommandOpen)) { _ in
            performOpen()
        }
        .onReceive(NotificationCenter.default.publisher(for: .documentCommandSave)) { _ in
            performSave()
        }
        .onReceive(NotificationCenter.default.publisher(for: .documentCommandSaveAs)) { _ in
            performSaveAs()
        }
        .onReceive(NotificationCenter.default.publisher(for: .documentCommandClose)) { _ in
            performCloseRequest()
        }
        .onReceive(NotificationCenter.default.publisher(for: .documentOpenURL)) { notification in
            guard let url = notification.object as? URL else { return }
            performOpenURL(url)
        }
        .onChange(of: projects.count) { _, _ in
            syncSelectedProject()
        }
        .onChange(of: selectedProject?.id) { _, _ in
            assistantActiveReport = nil
            assistantPreviousReport = nil
        }
        .onAppear {
            presentOnboardingIfNeeded()
        }
        .onReceive(NotificationCenter.default.publisher(for: .onboardingRequestShow)) { _ in
            presentOnboarding()
        }
    }

    private var workspaceView: some View {
        NavigationSplitView(columnVisibility: $columnVisibility) {
            ProjectListView(
                selectedProject: $selectedProject,
                columnVisibility: $columnVisibility,
                llmConfigured: llmSettings.isConfigured,
                onAddProject: presentAddProject,
                onShowSettings: { showingSettings = true },
                onSave: performSave,
                onClose: performCloseRequest
            )
                .navigationSplitViewColumnWidth(min: 220, ideal: 260)
        } detail: {
            Group {
                if let selectedProject {
                    ProjectDetailView(
                        project: selectedProject,
                        isAssistantPresented: $isAssistantPresented,
                        assistantActiveReport: $assistantActiveReport,
                        assistantPreviousReport: $assistantPreviousReport
                    )
                } else {
                    ContentUnavailableView(
                        "选择或创建项目",
                        systemImage: "folder",
                        description: Text("从左侧新建项目（如住宅、商业），然后在「简报录入」页提交素材。")
                    )
                }
            }
#if os(iOS)
            .toolbar {
                if horizontalSizeClass == .regular {
                    if columnVisibility == .detailOnly {
                        MooLogWorkspaceToolbar.sidebarLeading(
                            llmConfigured: llmSettings.isConfigured,
                            onAddProject: presentAddProject,
                            onShowSettings: { showingSettings = true },
                            onToggleSidebar: showProjectSidebar
                        )
                    }
                    MooLogWorkspaceToolbar.workspaceTrailing(
                        onSave: performSave,
                        onClose: performCloseRequest,
                        onAssistant: selectedProject == nil ? nil : { isAssistantPresented.toggle() }
                    )
                } else if selectedProject != nil {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            isAssistantPresented.toggle()
                        } label: {
                            Label("助手", systemImage: "sparkles")
                        }
                    }
                }
            }
#endif
            .assistantPresentation(isPresented: $isAssistantPresented) {
                if let selectedProject {
                    AssistantPanelView(
                        project: selectedProject,
                        projectReports: WeekHelper.reportsForProject(selectedProject),
                        activeReport: assistantActiveReport,
                        previousReport: assistantPreviousReport,
                        onClose: {
                            isAssistantPresented = false
                        }
                    )
                }
            }
        }
        .navigationTitle(documentController.windowTitle)
#if os(macOS)
        .navigationSubtitle(documentController.subtitle)
#endif
#if os(macOS)
        .toolbar {
            ToolbarItemGroup(placement: .automatic) {
                Button {
                    performSave()
                } label: {
                    Label("存储", systemImage: "square.and.arrow.down")
                }
                .help("存储工作区（⌘S）")

                Button {
                    performCloseRequest()
                } label: {
                    Label("关闭", systemImage: "xmark.circle")
                }
                .help("关闭工作区（⌘W）")
            }
        }
#endif
#if os(iOS)
        .toolbar {
            if horizontalSizeClass == .compact {
                MooLogWorkspaceToolbar.workspaceTrailing(
                    onSave: performSave,
                    onClose: performCloseRequest
                )
            }
        }
#endif
        .sheet(isPresented: $showingSettings) {
            SettingsView()
        }
        .alert("新建项目", isPresented: $showingAddProject) {
            TextField("项目名称", text: $newProjectName)
            Button("取消", role: .cancel) {}
            Button("创建") {
                addProject()
            }
            .disabled(newProjectName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        } message: {
            Text("例如：住宅、商业")
        }
        .onReceive(NotificationCenter.default.publisher(for: .llmSettingsDidChange)) { _ in
            llmSettings = LLMSettings.load()
        }
        .onAppear {
            syncSelectedProject()
            llmSettings = LLMSettings.load()
        }
    }

    private func presentAddProject() {
        newProjectName = ""
        showingAddProject = true
    }

    private func showProjectSidebar() {
        withAnimation {
            columnVisibility = .all
        }
    }

    private func addProject() {
        let name = newProjectName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }

        for project in projects {
            project.sortOrder += 1
        }

        let project = Project(name: name, sortOrder: 0)
        modelContext.insert(project)
        selectedProject = project
    }

    private var alertPresented: Binding<Bool> {
        Binding(
            get: { alertMessage != nil },
            set: { if !$0 { alertMessage = nil } }
        )
    }

    private func completeOnboarding() {
        OnboardingStore.markCompleted()
        showingOnboarding = false
    }

    private func presentOnboardingIfNeeded() {
        guard OnboardingStore.shouldShow else { return }
        presentOnboarding()
    }

    private func presentOnboarding() {
        guard !showingOnboarding else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(150))
            showingOnboarding = true
        }
    }

    private func completeOnboardingAndOpenSettings() {
        OnboardingStore.markCompleted()
        showingOnboarding = false
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            showingSettings = true
        }
    }

    private func syncSelectedProject() {
        if let selectedProject,
           projects.contains(where: { $0.persistentModelID == selectedProject.persistentModelID }) {
            return
        }
        selectedProject = projects.first
    }

    private func performOpen() {
#if os(macOS)
        do {
            let loaded = try documentController.requestOpen(context: modelContext)
            selectedProject = loaded.first
        } catch ProjectPackageError.openCancelled {
            return
        } catch {
            alertMessage = error.localizedDescription
        }
#else
        showingOpenImporter = true
#endif
    }

    private func performOpenURL(_ url: URL) {
        do {
            let loaded = try documentController.openDocument(at: url, context: modelContext)
            selectedProject = loaded.first
        } catch {
            alertMessage = error.localizedDescription
        }
    }

#if !os(macOS)
    private func handleOpenImporterResult(_ result: Result<[URL], Error>) {
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            performOpenURL(url)
        case .failure(let error):
            alertMessage = error.localizedDescription
        }
    }
#endif

    private func performSave() {
        do {
            _ = try documentController.saveDocument(context: modelContext)
        } catch ProjectPackageError.saveCancelled {
            return
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    private func performSaveAs() {
        do {
            _ = try documentController.saveDocumentAs(context: modelContext)
        } catch ProjectPackageError.saveCancelled {
            return
        } catch {
            alertMessage = error.localizedDescription
        }
    }

    private func performCloseRequest() {
        guard documentController.hasOpenWorkspace else { return }
        if documentController.isDirty {
            showingCloseConfirmation = true
        } else {
            documentController.closeWorkspace(context: modelContext, force: true)
            selectedProject = nil
        }
    }

    private func performSaveAndClose() {
        do {
            _ = try documentController.saveDocument(context: modelContext)
            documentController.closeWorkspace(context: modelContext, force: true)
            selectedProject = nil
        } catch {
            alertMessage = error.localizedDescription
        }
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Project.self, WeeklyReport.self, SourceMaterial.self, AssistantConversation.self, AssistantChatRecord.self], inMemory: true)
}
