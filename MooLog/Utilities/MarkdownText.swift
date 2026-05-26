//
//  MarkdownText.swift
//  MooLog
//

import SwiftUI

enum MarkdownText {
    static func attributed(from markdown: String) -> AttributedString? {
        try? AttributedString(
            markdown: markdown,
            options: .init(
                interpretedSyntax: .full,
                failurePolicy: .returnPartiallyParsedIfPossible
            )
        )
    }

    static func inline(from markdown: String) -> Text {
        if let attributed = attributed(from: markdown) {
            return Text(attributed)
        }
        if let attributed = try? AttributedString(
            markdown: markdown,
            options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
        ) {
            return Text(attributed)
        }
        return Text(markdown)
    }

    static func document(from markdown: String) -> some View {
        Group {
            if let attributed = attributed(from: markdown) {
                Text(attributed)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            } else {
                Text(markdown)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
            }
        }
    }
}
