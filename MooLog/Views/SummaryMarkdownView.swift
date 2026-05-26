//
//  SummaryMarkdownView.swift
//  MooLog
//

import SwiftUI

/// 按模板样式渲染 Markdown 总结
struct SummaryMarkdownView: View {
    let markdown: String
    var embedded: Bool = false

    private enum Block: Identifiable {
        case intro(index: Int, text: String)
        case projectHeading(index: Int, text: String)
        case sectionTitle(index: Int, text: String)
        case bullet(index: Int, text: String)
        case subBullet(index: Int, text: String)

        var id: Int {
            switch self {
            case .intro(let index, _),
                 .projectHeading(let index, _),
                 .sectionTitle(let index, _),
                 .bullet(let index, _),
                 .subBullet(let index, _):
                return index
            }
        }
    }

    var body: some View {
        Group {
            if embedded {
                content
            } else {
                ScrollView {
                    content
                }
            }
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: embedded ? 16 : 28) {
            ForEach(groupedSections) { section in
                sectionView(section)
            }
        }
        .frame(maxWidth: embedded ? .infinity : 720, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, embedded ? 0 : 24)
        .padding(.vertical, embedded ? 0 : 20)
        .textSelection(.enabled)
    }

    // MARK: - Parsing

    private var blocks: [Block] {
        parseBlocks(from: markdown)
    }

    private struct SectionGroup: Identifiable {
        let id: Int
        let intro: String?
        let projectHeading: String?
        let items: [Block]
    }

    private var groupedSections: [SectionGroup] {
        var sections: [SectionGroup] = []
        var pendingIntro: String?
        var currentHeading: String?
        var currentItems: [Block] = []

        func flushSection() {
            guard pendingIntro != nil || currentHeading != nil || !currentItems.isEmpty else { return }
            sections.append(SectionGroup(
                id: sections.count,
                intro: pendingIntro,
                projectHeading: currentHeading,
                items: currentItems
            ))
            pendingIntro = nil
            currentHeading = nil
            currentItems = []
        }

        for block in blocks {
            switch block {
            case .intro(_, let text):
                if currentHeading == nil && currentItems.isEmpty && pendingIntro == nil {
                    pendingIntro = text
                } else {
                    flushSection()
                    pendingIntro = text
                }
            case .projectHeading(_, let text):
                flushSection()
                currentHeading = text
            case .sectionTitle, .bullet, .subBullet:
                currentItems.append(block)
            }
        }
        flushSection()
        return sections
    }

    private func parseBlocks(from markdown: String) -> [Block] {
        var result: [Block] = []
        var seenProjectHeading = false
        var nextIndex = 0

        func append(_ block: Block) {
            result.append(block)
            nextIndex += 1
        }

        for line in markdown.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty else { continue }

            if let heading = matchProjectHeading(trimmed) {
                seenProjectHeading = true
                append(.projectHeading(index: nextIndex, text: heading))
            } else if let section = matchSectionTitle(trimmed) {
                append(.sectionTitle(index: nextIndex, text: section))
            } else if line.hasPrefix("  - ") {
                append(.subBullet(index: nextIndex, text: String(line.dropFirst(4))))
            } else if line.hasPrefix("- ") {
                append(.bullet(index: nextIndex, text: String(line.dropFirst(2))))
            } else if !seenProjectHeading {
                append(.intro(index: nextIndex, text: trimmed))
            } else {
                append(.bullet(index: nextIndex, text: trimmed))
            }
        }
        return result
    }

    private func matchProjectHeading(_ line: String) -> String? {
        guard line.hasPrefix("**"), line.hasSuffix("**") else { return nil }
        let inner = String(line.dropFirst(2).dropLast(2))
        guard inner.range(of: "^[一二三四五六七八九十\\d]+、", options: .regularExpression) != nil else {
            return nil
        }
        return inner
    }

    private func matchSectionTitle(_ line: String) -> String? {
        let titles = ["进展", "进展与变化", "后续计划"]
        for title in titles where line == "**\(title)**" {
            return title
        }
        return nil
    }

    // MARK: - Rendering

    @ViewBuilder
    private func sectionView(_ section: SectionGroup) -> some View {
        VStack(alignment: .leading, spacing: section.projectHeading == nil ? 0 : 16) {
            if let intro = section.intro {
                MarkdownText.inline(from: intro)
                    .font(.body)
                    .foregroundStyle(.secondary)
            }

            if let heading = section.projectHeading {
                MarkdownText.inline(from: "**\(heading)**")
                    .font(.title2.bold())
            }

            renderItems(section.items)
        }
    }

    private struct RenderGroup: Identifiable {
        let id: Int
        let sectionTitle: String?
        let sectionTopPadding: Bool
        let bullet: String?
        let subBullets: [String]
    }

    private func renderGroups(from items: [Block]) -> [RenderGroup] {
        var groups: [RenderGroup] = []
        var index = 0

        while index < items.count {
            switch items[index] {
            case .sectionTitle(_, let title):
                groups.append(RenderGroup(
                    id: groups.count,
                    sectionTitle: title,
                    sectionTopPadding: title == "后续计划",
                    bullet: nil,
                    subBullets: []
                ))
                index += 1
            case .bullet(_, let text):
                var subBullets: [String] = []
                index += 1
                while index < items.count, case .subBullet(_, let sub) = items[index] {
                    subBullets.append(sub)
                    index += 1
                }
                groups.append(RenderGroup(
                    id: groups.count,
                    sectionTitle: nil,
                    sectionTopPadding: false,
                    bullet: text,
                    subBullets: subBullets
                ))
            case .subBullet(_, let text):
                groups.append(RenderGroup(
                    id: groups.count,
                    sectionTitle: nil,
                    sectionTopPadding: false,
                    bullet: nil,
                    subBullets: [text]
                ))
                index += 1
            default:
                index += 1
            }
        }
        return groups
    }

    @ViewBuilder
    private func renderItems(_ items: [Block]) -> some View {
        ForEach(renderGroups(from: items)) { group in
            if let title = group.sectionTitle {
                sectionTitle(title)
                    .padding(.top, group.sectionTopPadding ? 8 : 0)
            } else if let bullet = group.bullet {
                VStack(alignment: .leading, spacing: 6) {
                    bulletRow(bullet)
                    ForEach(Array(group.subBullets.enumerated()), id: \.offset) { _, sub in
                        subBulletRow(sub)
                    }
                }
                .padding(.bottom, 4)
            } else if let sub = group.subBullets.first, group.subBullets.count == 1 {
                subBulletRow(sub)
            }
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        MarkdownText.inline(from: "**\(title)**")
            .font(.headline.bold())
    }

    private func bulletRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
            MarkdownText.inline(from: text)
        }
        .font(.body)
        .fixedSize(horizontal: false, vertical: true)
    }

    private func subBulletRow(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("◦")
                .foregroundStyle(.secondary)
            subBulletContent(text)
        }
        .font(.body)
        .padding(.leading, 16)
        .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func subBulletContent(_ text: String) -> some View {
        let labels = ["上上周：", "上周：", "本周：", "变化："]
        if let label = labels.first(where: { text.hasPrefix($0) }) {
            let body = String(text.dropFirst(label.count))
            HStack(alignment: .top, spacing: 0) {
                Text(label).fontWeight(.semibold)
                MarkdownText.inline(from: body)
            }
            .fixedSize(horizontal: false, vertical: true)
        } else {
            MarkdownText.inline(from: text)
        }
    }
}
