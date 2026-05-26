//
//  Enums.swift
//  MooLog
//

import Foundation

enum SourceType: String, Codable, CaseIterable {
    case text = "文本"
    case image = "图片"
}

enum OCRStatus: String, Codable {
    case pending = "待识别"
    case processing = "识别中"
    case done = "已完成"
    case failed = "失败"
}

enum LLMProcessedStatus: String, Codable {
    case pending = "待整理"
    case processing = "整理中"
    case done = "已整理"
    case failed = "整理失败"
    case skipped = "未启用"
}
