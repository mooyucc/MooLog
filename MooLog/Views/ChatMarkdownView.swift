//
//  ChatMarkdownView.swift
//  MooLog
//

import SwiftUI

/// 聊天气泡内的 Markdown 渲染（标题、段落、列表、引用、代码块等）
struct ChatMarkdownView: View {
    let markdown: String

    private struct BulletItem: Identifiable {
        let id: Int
        let text: String
        let subItems: [String]
    }

    private enum Block: Identifiable {
        case heading(id: Int, level: Int, text: String)
        case sectionTitle(id: Int, line: String)
        case paragraph(id: Int, text: String)
        case bulletList(id: Int, items: [BulletItem])
        case orderedList(id: Int, items: [BulletItem])
        case blockquote(id: Int, text: String)
        case codeBlock(id: Int, code: String)
        case divider(id: Int)

        var id: Int {
            switch self {
            case .heading(let id, _, _),
                 .sectionTitle(let id, _),
                 .paragraph(let id, _),
                 .bulletList(let id, _),
                 .orderedList(let id, _),
                 .blockquote(let id, _),
                 .codeBlock(let id, _),
                 .divider(let id):
                return id
            }
        }
    }

    var body: some View {
        let blocks = parseBlocks()
        Group {
            if blocks.isEmpty {
                MarkdownText.document(from: markdown)
            } else {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(blocks) { block in
                        blockView(block)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .textSelection(.enabled)
            }
        }
    }

    @ViewBuilder
    private func blockView(_ block: Block) -> some View {
        switch block {
        case .heading(_, let level, let text):
            MarkdownText.inline(from: text)
                .font(headingFont(level))
                .foregroundStyle(.primary)
                .padding(.top, level <= 2 ? 4 : 0)

        case .sectionTitle(_, let line):
            MarkdownText.inline(from: line)
                .font(.headline)
                .padding(.top, 2)

        case .paragraph(_, let text):
            MarkdownText.inline(from: text)
                .font(.body)
                .foregroundStyle(.primary)
                .fixedSize(horizontal: false, vertical: true)

        case .bulletList(_, let items):
            bulletListView(items)

        case .orderedList(_, let items):
            orderedListView(items)

        case .blockquote(_, let text):
            MarkdownText.inline(from: text)
                .font(.body)
                .foregroundStyle(.secondary)
                .padding(.leading, 12)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.secondary.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

        case .codeBlock(_, let code):
            Text(code)
                .font(.system(.caption, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(10)
                .background(Color.secondary.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                .textSelection(.enabled)

        case .divider:
            Divider()
                .padding(.vertical, 4)
        }
    }

    private func bulletListView(_ items: [BulletItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .font(.body)
                            .foregroundStyle(.secondary)
                        MarkdownText.inline(from: item.text)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(Array(item.subItems.enumerated()), id: \.offset) { _, sub in
                        HStack(alignment: .top, spacing: 8) {
                            Text("◦")
                                .font(.body)
                                .foregroundStyle(.tertiary)
                            MarkdownText.inline(from: sub)
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.leading, 16)
                    }
                }
            }
        }
    }

    private func orderedListView(_ items: [BulletItem]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .top, spacing: 8) {
                        Text("\(index + 1).")
                            .font(.body.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .frame(minWidth: 20, alignment: .trailing)
                        MarkdownText.inline(from: item.text)
                            .font(.body)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    ForEach(Array(item.subItems.enumerated()), id: \.offset) { _, sub in
                        HStack(alignment: .top, spacing: 8) {
                            Text("◦")
                                .font(.body)
                                .foregroundStyle(.tertiary)
                            MarkdownText.inline(from: sub)
                                .font(.body)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.leading, 28)
                    }
                }
            }
        }
    }

    private func headingFont(_ level: Int) -> Font {
        switch level {
        case 1: .title2.bold()
        case 2: .title3.bold()
        case 3: .headline.bold()
        default: .subheadline.bold()
        }
    }

    private func parseBlocks() -> [Block] {
        var blocks: [Block] = []
        var nextID = 0
        var paragraphLines: [String] = []
        var bulletItems: [BulletItem] = []
        var orderedItems: [BulletItem] = []
        var listKind: ListKind?
        var nextBulletID = 0

        let lines = markdown.components(separatedBy: "\n")
        var lineIndex = 0

        enum ListKind {
            case bullet
            case ordered
        }

        func flushParagraph() {
            let text = paragraphLines
                .joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !text.isEmpty {
                blocks.append(.paragraph(id: nextID, text: text))
                nextID += 1
            }
            paragraphLines = []
        }

        func flushList() {
            guard let kind = listKind else { return }
            switch kind {
            case .bullet where !bulletItems.isEmpty:
                blocks.append(.bulletList(id: nextID, items: bulletItems))
                nextID += 1
            case .ordered where !orderedItems.isEmpty:
                blocks.append(.orderedList(id: nextID, items: orderedItems))
                nextID += 1
            default:
                break
            }
            bulletItems = []
            orderedItems = []
            listKind = nil
        }

        func appendSubBullet(_ text: String) {
            switch listKind {
            case .bullet:
                guard !bulletItems.isEmpty else {
                    bulletItems.append(BulletItem(id: nextBulletID, text: text, subItems: []))
                    nextBulletID += 1
                    return
                }
                var last = bulletItems.removeLast()
                last = BulletItem(id: last.id, text: last.text, subItems: last.subItems + [text])
                bulletItems.append(last)
            case .ordered:
                guard !orderedItems.isEmpty else {
                    orderedItems.append(BulletItem(id: nextBulletID, text: text, subItems: []))
                    nextBulletID += 1
                    return
                }
                var last = orderedItems.removeLast()
                last = BulletItem(id: last.id, text: last.text, subItems: last.subItems + [text])
                orderedItems.append(last)
            case .none:
                bulletItems.append(BulletItem(id: nextBulletID, text: text, subItems: []))
                nextBulletID += 1
                listKind = .bullet
            }
        }

        func appendTopBullet(_ text: String) {
            bulletItems.append(BulletItem(id: nextBulletID, text: text, subItems: []))
            nextBulletID += 1
        }

        func appendTopOrdered(_ text: String) {
            orderedItems.append(BulletItem(id: nextBulletID, text: text, subItems: []))
            nextBulletID += 1
        }

        while lineIndex < lines.count {
            let rawLine = lines[lineIndex]
            let trimmed = rawLine.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("```") {
                flushList()
                flushParagraph()
                lineIndex += 1
                var codeLines: [String] = []
                while lineIndex < lines.count {
                    let codeLine = lines[lineIndex]
                    if codeLine.trimmingCharacters(in: .whitespaces).hasPrefix("```") {
                        lineIndex += 1
                        break
                    }
                    codeLines.append(codeLine)
                    lineIndex += 1
                }
                let code = codeLines.joined(separator: "\n")
                if !code.isEmpty {
                    blocks.append(.codeBlock(id: nextID, code: code))
                    nextID += 1
                }
                continue
            }

            if trimmed.isEmpty {
                flushList()
                flushParagraph()
                lineIndex += 1
                continue
            }

            let indent = rawLine.prefix(while: { $0 == " " }).count

            if trimmed.allSatisfy({ $0 == "-" || $0 == "*" || $0 == " " }) ||
                trimmed == "---" || trimmed == "***" || trimmed == "___" {
                flushList()
                flushParagraph()
                blocks.append(.divider(id: nextID))
                nextID += 1
                lineIndex += 1
                continue
            }

            if let heading = matchHeading(trimmed) {
                flushList()
                flushParagraph()
                blocks.append(.heading(id: nextID, level: heading.level, text: heading.text))
                nextID += 1
                lineIndex += 1
                continue
            }

            if matchSectionTitle(trimmed) {
                flushList()
                flushParagraph()
                blocks.append(.sectionTitle(id: nextID, line: trimmed))
                nextID += 1
                lineIndex += 1
                continue
            }

            if let quote = matchBlockquote(trimmed) {
                flushList()
                flushParagraph()
                blocks.append(.blockquote(id: nextID, text: quote))
                nextID += 1
                lineIndex += 1
                continue
            }

            if indent >= 2, let item = matchBullet(trimmed) {
                flushParagraph()
                if listKind == nil { listKind = .bullet }
                appendSubBullet(item)
                lineIndex += 1
                continue
            }

            if let item = matchBullet(trimmed) {
                flushParagraph()
                if listKind != .bullet {
                    flushList()
                    listKind = .bullet
                }
                appendTopBullet(item)
                lineIndex += 1
                continue
            }

            if indent >= 2, let item = matchOrdered(trimmed) {
                flushParagraph()
                if listKind == nil { listKind = .ordered }
                appendSubBullet(item)
                lineIndex += 1
                continue
            }

            if let item = matchOrdered(trimmed) {
                flushParagraph()
                if listKind != .ordered {
                    flushList()
                    listKind = .ordered
                }
                appendTopOrdered(item)
                lineIndex += 1
                continue
            }

            flushList()
            paragraphLines.append(trimmed)
            lineIndex += 1
        }

        flushList()
        flushParagraph()
        return blocks
    }

    private func matchHeading(_ line: String) -> (level: Int, text: String)? {
        var level = 0
        for char in line {
            if char == "#" { level += 1 } else { break }
        }
        guard (1...6).contains(level) else { return nil }
        let index = line.index(line.startIndex, offsetBy: level)
        guard index < line.endIndex, line[index] == " " else { return nil }
        let text = String(line[line.index(after: index)...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        return (level, text)
    }

    private func matchSectionTitle(_ line: String) -> Bool {
        guard line.hasPrefix("**"), line.hasSuffix("**"), line.count > 4 else { return false }
        let inner = String(line.dropFirst(2).dropLast(2))
        return !inner.isEmpty && !inner.contains("**")
    }

    private func matchBlockquote(_ line: String) -> String? {
        guard line.hasPrefix("> ") else { return nil }
        return String(line.dropFirst(2))
    }

    private func matchBullet(_ line: String) -> String? {
        if line.hasPrefix("- ") { return String(line.dropFirst(2)) }
        if line.hasPrefix("* ") { return String(line.dropFirst(2)) }
        if line.hasPrefix("+ ") { return String(line.dropFirst(2)) }
        if line.hasPrefix("• ") { return String(line.dropFirst(2)) }
        return nil
    }

    private func matchOrdered(_ line: String) -> String? {
        guard let dotIndex = line.firstIndex(of: ".") else { return nil }
        let numberPart = line[..<dotIndex]
        guard !numberPart.isEmpty, numberPart.allSatisfy(\.isNumber) else { return nil }
        let afterDot = line.index(after: dotIndex)
        guard afterDot < line.endIndex, line[afterDot] == " " else { return nil }
        return String(line[line.index(after: afterDot)...])
    }
}
