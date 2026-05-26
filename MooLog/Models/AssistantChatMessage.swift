//
//  AssistantChatMessage.swift
//  MooLog
//

import Foundation

enum AssistantChatRole: String, Codable {
    case user
    case assistant
}

struct AssistantChatMessage: Identifiable, Equatable {
    let id: UUID
    let role: AssistantChatRole
    let content: String
    let createdAt: Date

    init(id: UUID = UUID(), role: AssistantChatRole, content: String, createdAt: Date = .now) {
        self.id = id
        self.role = role
        self.content = content
        self.createdAt = createdAt
    }

    /// 欢迎语等系统提示，不支持重新生成
    var isSystemNotice: Bool {
        role == .assistant && (content.hasPrefix("你好，我是") || content.hasPrefix("已切换到"))
    }
}

struct AssistantQuickAction: Identifiable {
    let id: String
    let title: String
    /// 对话中展示给用户的简短用语
    let displayText: String
    /// 发送给大模型的完整指令（不展示给用户）
    let prompt: String
    let icon: String

    static let defaults: [AssistantQuickAction] = [
        AssistantQuickAction(
            id: "weekly-overview",
            title: "本周概览",
            displayText: "看看本周工作情况",
            prompt: "请简要概览当前选定简报批次的工作内容：列出各分类下的主要进展与后续计划要点。使用章节标题与无序列表，语言简洁通顺，不套用完整正式汇报格式，不编造素材中不存在的内容。",
            icon: "list.bullet.rectangle"
        ),
        AssistantQuickAction(
            id: "compare-last-week",
            title: "对比上周",
            displayText: "对比上周和本周的变化",
            prompt: "请按「环比对比总结」格式规范，对比上一周与当前周的素材内容变化。每个分类下保留「上周 / 本周 / 变化」三行子条目，并列出后续计划。对各行描述进行润色优化，删除重复与口语化表达。",
            icon: "arrow.left.arrow.right"
        ),
        AssistantQuickAction(
            id: "extract-highlights",
            title: "提炼亮点",
            displayText: "提炼几条工作亮点",
            prompt: "请从当前简报素材中提炼 3–5 条可向领导汇报的工作亮点或关键成果。每条用一句话说明「做了什么、取得什么结果」，按重要性排序。使用 **亮点** 作为章节标题，一级列表呈现，不编造素材中不存在的内容。",
            icon: "star"
        ),
        AssistantQuickAction(
            id: "summarize-todos",
            title: "汇总待办",
            displayText: "整理还有哪些待办",
            prompt: "请从当前简报素材中提取所有未完成事项、待跟进任务与后续计划，合并同类项并去重。使用 **待办事项** 作为章节标题，一级列表呈现；如有明确责任人或截止时间可标注。数据不足时说明缺少哪些信息。",
            icon: "checklist"
        ),
        AssistantQuickAction(
            id: "risk-blockers",
            title: "风险阻塞",
            displayText: "有哪些风险和阻塞",
            prompt: "请从当前批次及历史素材中识别受阻或可能延误的工作，分析原因并给出下周优先处理建议。使用 Markdown 排版：用 **章节标题**、有序/无序列表，必要时用二级列表补充原因与建议。",
            icon: "exclamationmark.triangle"
        ),
        AssistantQuickAction(
            id: "report-summary",
            title: "生成汇报摘要",
            displayText: "写一段简短汇报摘要",
            prompt: "请基于当前简报素材生成一段可直接转发给领导的汇报摘要，控制在 200 字以内。涵盖本周核心进展与下周重点，语气正式简洁，适合微信或邮件发送。不要输出完整详细简报，不编造素材中不存在的内容。",
            icon: "text.quote"
        ),
    ]

    static func action(for id: String) -> AssistantQuickAction? {
        defaults.first { $0.id == id }
    }
}

enum AssistantQuickActionMessage {
    private static let prefix = "⟦moolog-quick:"
    private static let suffix = "⟧"

    static func encoded(actionID: String) -> String {
        "\(prefix)\(actionID)\(suffix)"
    }

    static func actionID(from content: String) -> String? {
        guard content.hasPrefix(prefix), content.hasSuffix(suffix) else { return nil }
        let start = content.index(content.startIndex, offsetBy: prefix.count)
        let end = content.index(content.endIndex, offsetBy: -suffix.count)
        guard start < end else { return nil }
        return String(content[start..<end])
    }

    static func displayText(for content: String) -> String {
        guard let id = actionID(from: content),
              let action = AssistantQuickAction.action(for: id) else {
            return content
        }
        return action.displayText
    }

    static func llmMessage(from content: String) -> String {
        guard let id = actionID(from: content),
              let action = AssistantQuickAction.action(for: id) else {
            return content
        }
        return action.prompt
    }
}
