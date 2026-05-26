//
//  ProjectDetailView.swift
//  MooLog
//

import SwiftUI
import SwiftData

struct ProjectDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var project: Project
    @Binding var isAssistantPresented: Bool
    @Binding var assistantActiveReport: WeeklyReport?
    @Binding var assistantPreviousReport: WeeklyReport?

    @State private var selectedTab: ReportTab = .capture
    @State private var selectedReport: WeeklyReport?
    @State private var reportPendingDeletion: WeeklyReport?

    private var projectReports: [WeeklyReport] {
        WeekHelper.reportsForProject(project)
    }

    private var activeReport: WeeklyReport? {
        if let selectedReport,
           project.reports.contains(where: { $0.persistentModelID == selectedReport.persistentModelID }) {
            return selectedReport
        }
        return projectReports.first
    }

    private var previousReport: WeeklyReport? {
        guard let activeReport else { return nil }
        return WeekHelper.previousReport(before: activeReport, in: projectReports)
    }

    private var allProjectSources: [SourceMaterial] {
        projectReports.flatMap(\.sources)
    }

    var body: some View {
        mainContent
            .navigationTitle(project.name)
#if os(macOS)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isAssistantPresented.toggle()
                } label: {
                    Label("助手", systemImage: "sparkles")
                }
                .help("打开 AI 助手")
            }
        }
#endif
        .onAppear {
            syncSelectedReport()
            syncAssistantContext()
        }
        .onChange(of: project.reports.count) { _, _ in
            syncSelectedReport()
            syncAssistantContext()
        }
        .onChange(of: selectedReport?.persistentModelID) { _, _ in
            syncAssistantContext()
        }
        .onChange(of: project.id) { _, _ in
            syncSelectedReport()
            syncAssistantContext()
        }
        .alert("删除简报批次", isPresented: Binding(
            get: { reportPendingDeletion != nil },
            set: { if !$0 { reportPendingDeletion = nil } }
        )) {
            Button("取消", role: .cancel) {
                reportPendingDeletion = nil
            }
            Button("删除", role: .destructive) {
                if let report = reportPendingDeletion {
                    deleteReport(report)
                }
                reportPendingDeletion = nil
            }
        } message: {
            if let report = reportPendingDeletion {
                Text("将删除「\(WeekHelper.weekDisplayTitle(for: report))」及其全部 \(report.sources.count) 条素材，此操作不可撤销。")
            }
        }
    }

    private var mainContent: some View {
        VStack(spacing: 0) {
            Picker("视图", selection: $selectedTab) {
                ForEach(ReportTab.allCases) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .mooLogContentWidth()

            if selectedTab != .capture {
                weekSelectionBar
            }

            Group {
                switch selectedTab {
                case .capture:
                    captureTab
                case .weeklyReport:
                    weeklyReportTab
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    @ViewBuilder
    private var weekSelectionBar: some View {
        if !projectReports.isEmpty {
            MooLogContentCard {
                HStack(alignment: .center, spacing: 16) {
                    MooLogSectionHeader(
                        title: "简报批次",
                        systemImage: "calendar",
                        subtitle: activeReport.map { WeekHelper.weekDisplayTitle(for: $0) }
                    )

                    Spacer(minLength: 12)

                    Picker("简报批次", selection: $selectedReport) {
                        ForEach(projectReports) { report in
                            Text(WeekHelper.weekDisplayTitle(for: report))
                                .tag(Optional(report))
                        }
                    }
                    .labelsHidden()
                    .frame(maxWidth: 280)

                    if let activeReport {
                        Button(role: .destructive) {
                            reportPendingDeletion = activeReport
                        } label: {
                            Label("删除批次", systemImage: "trash")
                        }
                        .mooLogGlassButtonStyle()
                        .controlSize(.small)
                        .help("删除当前简报批次及全部素材")
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
            .padding(.bottom, 4)
            .mooLogContentWidth()
        }
    }

    private var emptyWeekPlaceholder: some View {
        ContentUnavailableView(
            "暂无简报批次",
            systemImage: "calendar",
            description: Text("在「简报录入」页提交素材，系统会按素材日期自动创建批次。")
        )
    }

    private var captureTab: some View {
        Group {
            if allProjectSources.isEmpty {
                VStack(spacing: MooLogLayout.sectionSpacing) {
                    CaptureSectionView(
                        project: project,
                        onReportAssigned: { report in
                            selectedReport = report
                        }
                    )
                    .padding(.horizontal, 24)
                    .padding(.top, 20)
                    .mooLogContentWidth()

                    ContentUnavailableView {
                        Label("暂无采集素材", systemImage: "tray")
                    } description: {
                        Text("在上方粘贴文本或上传截图，素材会自动归入对应简报批次。")
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: MooLogLayout.sectionSpacing) {
                        CaptureSectionView(
                            project: project,
                            onReportAssigned: { report in
                                selectedReport = report
                            }
                        )

                        collectedMaterialsSection
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                    .mooLogContentWidth()
                }
            }
        }
    }

    private var collectedMaterialsSection: some View {
        VStack(alignment: .leading, spacing: MooLogLayout.compactSpacing) {
            MooLogSectionHeader(
                title: "已采集素材",
                systemImage: "tray.full",
                subtitle: "\(allProjectSources.count) 条素材，按简报批次分组"
            )

            ForEach(projectReports.filter { !$0.sources.isEmpty }) { report in
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 8) {
                        Text(WeekHelper.weekDisplayTitle(for: report))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Spacer(minLength: 8)

                        Button(role: .destructive) {
                            reportPendingDeletion = report
                        } label: {
                            Label("删除批次", systemImage: "trash")
                        }
                        .mooLogGlassButtonStyle()
                        .controlSize(.small)
                        .help("删除此简报批次及全部素材")
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 8)

                    VStack(spacing: 8) {
                        ForEach(report.sources.sorted(by: { $0.createdAt > $1.createdAt })) { source in
                            SourceMaterialRow(source: source)
                        }
                    }
                }
            }
        }
    }

    private var sortedActiveSources: [SourceMaterial] {
        guard let activeReport else { return [] }
        return activeReport.sources.sorted { $0.createdAt > $1.createdAt }
    }

    @ViewBuilder
    private var weeklyReportTab: some View {
        if let activeReport {
            if sortedActiveSources.isEmpty {
                ContentUnavailableView {
                    Label("暂无简报内容", systemImage: "doc.text")
                } description: {
                    Text("在「简报录入」页提交素材后，整理后的内容会在此按批次展示。")
                } actions: {
                    Button("前往简报录入") {
                        selectedTab = .capture
                    }
                    .mooLogGlassProminentButtonStyle()
                }
                .padding(.vertical, 32)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: MooLogLayout.sectionSpacing) {
                        weeklyReportHeader(for: activeReport)

                        ForEach(sortedActiveSources) { source in
                            BeautifiedSourceContentView(source: source)
                                .contextMenu {
                                    Button("删除", role: .destructive) {
                                        modelContext.delete(source)
                                    }
                                }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 20)
                    .mooLogContentWidth()
                }
            }
        } else {
            emptyWeekPlaceholder
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func weeklyReportHeader(for report: WeeklyReport) -> some View {
        let processedCount = sortedActiveSources.filter { $0.llmProcessedStatus == .done }.count

        return MooLogSectionHeader(
            title: WeekHelper.weekDisplayTitle(for: report),
            systemImage: "doc.text.magnifyingglass",
            subtitle: "\(sortedActiveSources.count) 条素材 · \(processedCount) 条已整理 · 按采集时间排序"
        )
    }

    private func syncSelectedReport() {
        if let selectedReport,
           project.reports.contains(where: { $0.persistentModelID == selectedReport.persistentModelID }) {
            return
        }
        selectedReport = projectReports.first
    }

    private func syncAssistantContext() {
        assistantActiveReport = activeReport
        assistantPreviousReport = previousReport
    }

    private func deleteReport(_ report: WeeklyReport) {
        if selectedReport?.persistentModelID == report.persistentModelID {
            selectedReport = nil
        }
        modelContext.delete(report)
        syncSelectedReport()
    }
}
