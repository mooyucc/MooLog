//
//  AssistantMarkdownView.swift
//  MooLog
//

import SwiftUI

/// 助手消息统一 Markdown 渲染
struct AssistantMarkdownView: View {
    let markdown: String

    var body: some View {
        if Self.isReportStyle(markdown) {
            SummaryMarkdownView(markdown: markdown, embedded: true)
        } else {
            ChatMarkdownView(markdown: markdown)
        }
    }

    /// 工作汇报模板（含 **一、项目名** 与 **进展** 等章节）使用专用排版
    static func isReportStyle(_ text: String) -> Bool {
        let hasProjectHeading = text.range(
            of: "\\*\\*[一二三四五六七八九十\\d]+、",
            options: .regularExpression
        ) != nil
        guard hasProjectHeading else { return false }
        return text.contains("**进展与变化**")
            || (text.contains("**进展**") && text.contains("**后续计划**"))
    }
}
