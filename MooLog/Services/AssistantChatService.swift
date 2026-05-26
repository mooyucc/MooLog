//
//  AssistantChatService.swift
//  MooLog
//

import Foundation

enum AssistantChatService {
    static func welcomeMessage(
        projectName: String,
        latestReport: WeeklyReport?,
        totalWeekCount: Int = 0
    ) -> String {
        let weekTitle = latestReport.map { WeekHelper.weekDisplayTitle(for: $0) } ?? "暂无简报"

        var lines = [
            "你好，我是 **\(projectName)** 的简报助手。",
            "",
            "最新简报：**\(weekTitle)**。",
        ]

        if totalWeekCount > 0 {
            lines.append("项目共有 **\(totalWeekCount)** 个简报批次的历史数据，可整理跨周时间线与完整历程。")
        } else if latestReport == nil {
            lines.append("你可以先在「简报录入」页提交素材，或直接问我如何整理简报。")
        }

        lines.append("")
        lines.append("「简报查看」页展示整理后的简报内容；需要总结、对比或风险分析时，在此按需提问即可。")
        lines.append("")
        lines.append("如需修正整理结果，可直接说明要改什么；我会给出修改建议，你确认后可**应用到素材**。")
        lines.append("")
        lines.append("对话记录会自动保存。你可以直接提问，或使用下方快捷指令。")
        return lines.joined(separator: "\n")
    }

    static func sendMessage(
        userMessage: String,
        history: [AssistantChatMessage],
        contextJSON: String,
        settings: LLMSettings
    ) async throws -> String {
        guard settings.isConfigured else {
            throw ParserError.missingAPIKey
        }

        var messages: [LLMChatMessage] = [
            LLMChatMessage(role: "system", content: systemPrompt(contextJSON: contextJSON))
        ]

        for item in history where !item.isSystemNotice {
            let role = item.role == .user ? "user" : "assistant"
            let content = item.role == .user
                ? AssistantQuickActionMessage.llmMessage(from: item.content)
                : item.content
            messages.append(LLMChatMessage(role: role, content: content))
        }

        messages.append(LLMChatMessage(role: "user", content: userMessage))

        let result = try await LLMService.chatCompletion(
            messages: messages,
            settings: settings,
            temperature: 0.35
        )
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func systemPrompt(contextJSON: String) -> String {
        """
        你是 MooLog 项目简报助手，帮助用户总结工作、对比周次变化、识别风险并撰写汇报。

        规则：
        1. 必须基于下方 JSON 中的素材数据回答，不得编造不存在的工作内容
        2. 引用具体内容时注明所属周次（weekLabel / displayWeek）
        3. 若数据不足以回答，明确说明缺少什么信息，不要猜测
        4. 用户追问时结合对话历史，保持前后一致
        5. 撰写总结/对比时，从 beautifiedContent 中理解语义并输出专业汇报，不得原样粘贴素材

        素材修正（用户要求修改、修正、润色、补全整理后内容时）：
        - 根据用户指示修正 beautifiedContent；必要时对照 rawContent，确保不丢失事实、不编造
        - 回复正文简要说明修改了哪些内容，不要粘贴完整修正稿
        - 在正文末尾附加 material-edits JSON 代码块（用户不可见，由 App 解析应用）：
        ```material-edits
        [{"materialId":"JSON中的materialId","cleanedSummary":"完整修正后的 Markdown","summary":"可选，更新后的2-3句摘要"}]
        ```
        - materialId 必须使用 JSON 数据中提供的值，不得编造
        - 若只修改部分素材，只提交对应条目；非修正类问题不要输出 material-edits 块

        数据范围说明：
        - availableWeeks：项目全部已有简报批次
        - activeWeekMaterials：当前选定批次（activeWeek）的整理后素材全文
        - allMaterialsByWeek：全部历史素材，按时间从旧到新排列
        - 用户询问时间线、追溯、完整历程、跨周对比时，必须检索 allMaterialsByWeek 的全部周次
        - 只有当 allMaterialsByWeek 中确实不存在更早记录时，才可说明「现有数据从 XX 周起」

        输出格式规范（总结与对比类回答）：

        【单周总结】
        - 开头引导语：根据下属提交的{项目}工作简报（截至{日期}），总结如下：
        - **一、{项目路径名}**
        - **进展**
        - 一级列表 `- **{分类名}**：{进展描述}` 或带二级 `- {子项}`
        - **后续计划**
        - 一级列表 `- {计划条目}`

        【环比对比总结（上周 vs 本周）】
        - 开头：结合上周（截至X）与本周（截至Y）的{项目}工作简报，综合总结如下：
        - **一、{项目路径名}**
        - **进展与变化**
        - 每个工作类别一条一级列表，分类名加粗：
          - **{分类名}**
            - 上周：{上周进展}
            - 本周：{本周进展}
            - 变化：{一句话概括关键差异，不超过40字}
        - **后续计划**
        - 一级列表 `- {计划条目}`

        格式细节：
        - 不要使用 # 标题语法，章节标题用 `**一、项目名**`、`**进展与变化**`、`**后续计划**`
        - 一级列表用 `-`，二级缩进两个空格 `  -`
        - 「变化」只写关键差异，禁止重复粘贴两周全文
        - 语言通顺、简洁、适合向领导汇报

        项目数据（JSON）：
        \(contextJSON)
        """
    }
}
