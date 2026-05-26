//
//  CaptureProcessingService.swift
//  MooLog
//

import Foundation

struct CaptureProcessingResult {
    let cleanedText: String
    let summary: String
    let documentDate: Date?
}

enum CaptureProcessingService {
    static func process(rawContent: String) async throws -> CaptureProcessingResult {
        let settings = LLMSettings.load()
        guard settings.isConfigured else {
            throw ParserError.missingAPIKey
        }

        let prompt = """
        你是项目管理文档整理助手。以下文本来自简报/进度汇报截图的 OCR 识别、文本粘贴或随手记录，可能含噪声、断行、乱码，也可能完全没有固定格式。

        请理解语义后整理为便于阅读的 Markdown 简报（cleanedText 字段）。

        若原文已有明确结构，参考如下格式：
        根据下属提交的工作简报（截至2026年5月22日），总结如下：

        **一、0502地块住宅项目**

        **进展**
        - **内部决策（拾板/限高突破）：** 向区里汇报，调整其他地块方向，计划线下会议沟通。
        - **CMFP（美学及材料管控）：** 起草工作内容，设计费24万，与GAD等技术交底。
        - **方案设计：**
          - 基于限高不确定性讨论调整方向，与营销部协调。
          - 户型优化及样板房需求讨论。

        **后续计划**
        - 下周线下沟通限高突破事宜。
        - 周一完成 CMFP 报价。

        若原文为非结构化口述/笔记/会议纪要，按语义归纳分组，同样使用 **分类（子主题）：** 描述 格式标注每条工作。

        整理要求：
        1. 保留原文所有关键信息，修正 OCR 错误，去除噪声
        2. 按项目或主题分组；有明确项目名时使用「一、二、三、」编号
        3. 进展按工作分类组织，格式为 **分类（子主题）：** 描述；无子主题时 **分类：** 描述
        4. 有多个子项进展时使用缩进 bullet
        5. 后续计划单独列出，每条一行 bullet
        6. 原文无分类标记时，根据语义推断并标注分类，不要省略

        返回 JSON 对象，字段如下：
        - documentDate: 文档日期，格式 YYYY-MM-DD，无法识别则为 null
        - summary: 2-3 句话概括本次汇报的核心内容
        - cleanedText: 上述格式的完整 Markdown 简报

        只返回 JSON，不要其他说明。

        原始文本：
        \(rawContent)
        """

        let response = try await LLMService.chatCompletion(prompt: prompt, settings: settings, temperature: 0.1)
        let jsonText = LLMService.extractJSON(from: response)
        guard let jsonData = jsonText.data(using: .utf8) else {
            throw ParserError.emptyResponse
        }

        let item = try JSONDecoder().decode(CaptureProcessingItem.self, from: jsonData)
        return CaptureProcessingResult(
            cleanedText: item.cleanedText ?? rawContent,
            summary: item.summary ?? "",
            documentDate: parseDate(item.documentDate)
        )
    }

    private static func parseDate(_ string: String?) -> Date? {
        guard let string, !string.isEmpty, string.lowercased() != "null" else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        for format in ["yyyy-MM-dd", "yyyy/M/d", "yyyy年M月d日"] {
            formatter.dateFormat = format
            if let date = formatter.date(from: string) { return date }
        }
        return nil
    }
}

private struct CaptureProcessingItem: Decodable {
    let documentDate: String?
    let summary: String?
    let cleanedText: String?
}
