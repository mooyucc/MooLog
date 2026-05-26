//
//  MooLogDesign.swift
//  MooLog
//

import SwiftUI

enum MooLogLayout {
    static let contentMaxWidth: CGFloat = 760
    static let cardCornerRadius: CGFloat = 12
    static let sectionSpacing: CGFloat = 24
    static let cardPadding: CGFloat = 16
    static let compactSpacing: CGFloat = 12
}

/// App Store 风格侧边栏背景：毛玻璃 + 顶部淡青渐变
struct MooLogSidebarBackground: View {
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            Rectangle()
                .fill(.ultraThinMaterial)

            LinearGradient(
                colors: gradientColors,
                startPoint: .top,
                endPoint: .bottom
            )
            .opacity(colorScheme == .dark ? 0.45 : 0.72)
        }
        .ignoresSafeArea()
    }

    private var gradientColors: [Color] {
        if colorScheme == .dark {
            return [
                Color(red: 0.16, green: 0.20, blue: 0.24),
                Color(red: 0.11, green: 0.12, blue: 0.13),
            ]
        }
        return [
            Color(red: 230 / 255, green: 247 / 255, blue: 249 / 255),
            Color(red: 249 / 255, green: 249 / 255, blue: 249 / 255),
        ]
    }
}

struct MooLogSectionHeader: View {
    let title: String
    var systemImage: String?
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label {
                Text(title)
                    .font(.headline)
            } icon: {
                if let systemImage {
                    Image(systemName: systemImage)
                        .foregroundStyle(.secondary)
                }
            }

            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct MooLogContentCard<Content: View>: View {
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(MooLogLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
                    .fill(.background.secondary)
            }
            .overlay {
                RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
                    .strokeBorder(.quaternary.opacity(0.5), lineWidth: 0.5)
            }
    }
}

struct MooLogStatusBadge: View {
    enum Tone {
        case neutral, success, warning, danger, accent

        var foreground: Color {
            switch self {
            case .neutral: .secondary
            case .success: .green
            case .warning: .orange
            case .danger: .red
            case .accent: .blue
            }
        }

        var background: Color {
            foreground.opacity(0.12)
        }
    }

    let text: String
    var systemImage: String?
    var tone: Tone = .neutral

    var body: some View {
        HStack(spacing: 4) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.caption2.weight(.semibold))
            }
            Text(text)
                .font(.caption2.weight(.medium))
        }
        .foregroundStyle(tone.foreground)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(tone.background, in: Capsule())
    }
}

struct MooLogInteractiveCard<Content: View>: View {
    @State private var isHovered = false
    @ViewBuilder var content: () -> Content

    var body: some View {
        content()
            .padding(MooLogLayout.cardPadding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground(hovered: isHovered))
            .overlay(cardBorder(hovered: isHovered))
            .animation(.easeOut(duration: 0.15), value: isHovered)
            .onHover { isHovered = $0 }
    }
}

@ViewBuilder
private func cardBackground(hovered: Bool) -> some View {
    RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
        .fill(hovered ? Color.secondary.opacity(0.08) : Color.secondary.opacity(0.05))
}

@ViewBuilder
private func cardBorder(hovered: Bool) -> some View {
    RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
        .strokeBorder(.quaternary.opacity(hovered ? 0.8 : 0.4), lineWidth: 0.5)
}

struct MooLogCaptureSection<Content: View>: View {
    let title: String
    var systemImage: String
    var subtitle: String?
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: MooLogLayout.compactSpacing) {
            MooLogSectionHeader(title: title, systemImage: systemImage, subtitle: subtitle)
            content()
        }
    }
}

struct MooLogBanner: View {
    enum Style {
        case success
        case warning

        var icon: String {
            switch self {
            case .success: "sparkles"
            case .warning: "exclamationmark.triangle.fill"
            }
        }

        var tint: Color {
            switch self {
            case .success: .green
            case .warning: .orange
            }
        }
    }

    let title: String
    let message: String
    var badge: String?
    var style: Style

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: style.icon)
                .font(.body.weight(.semibold))
                .foregroundStyle(style.tint)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            if let badge {
                Text(badge)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.green)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.green.opacity(0.12), in: Capsule())
            }
        }
        .padding(14)
        .background {
            RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
                .fill(style.tint.opacity(0.06))
        }
        .overlay {
            RoundedRectangle(cornerRadius: MooLogLayout.cardCornerRadius, style: .continuous)
                .strokeBorder(style.tint.opacity(0.15), lineWidth: 0.5)
        }
    }
}

extension View {
    func mooLogContentWidth() -> some View {
        frame(maxWidth: MooLogLayout.contentMaxWidth)
            .frame(maxWidth: .infinity)
    }

    /// macOS 侧边栏：App Store 风格淡青渐变背景
    @ViewBuilder
    func mooLogAppStoreSidebarBackground() -> some View {
#if os(macOS)
        scrollContentBackground(.hidden)
            .background {
                MooLogSidebarBackground()
            }
#else
        self
#endif
    }

    /// Glass 按钮样式；macOS 26 以下降级为 `.bordered`
    @ViewBuilder
    func mooLogGlassButtonStyle() -> some View {
        if #available(macOS 26.0, iOS 26.0, visionOS 26.0, *) {
            buttonStyle(.glass)
        } else {
            buttonStyle(.bordered)
        }
    }

    /// Glass 强调按钮样式；macOS 26 以下降级为 `.borderedProminent`
    @ViewBuilder
    func mooLogGlassProminentButtonStyle() -> some View {
        if #available(macOS 26.0, iOS 26.0, visionOS 26.0, *) {
            buttonStyle(.glassProminent)
        } else {
            buttonStyle(.borderedProminent)
        }
    }
}

/// Glass 容器；macOS 26 以下直接渲染内容，不合并玻璃效果
struct MooLogGlassContainer<Content: View>: View {
    var spacing: CGFloat = 8
    @ViewBuilder var content: () -> Content

    var body: some View {
        if #available(macOS 26.0, iOS 26.0, visionOS 26.0, *) {
            GlassEffectContainer(spacing: spacing, content: content)
        } else {
            content()
        }
    }
}

extension LLMProcessedStatus {
    var badgeTone: MooLogStatusBadge.Tone {
        switch self {
        case .done: .success
        case .processing, .pending: .warning
        case .failed: .danger
        case .skipped: .neutral
        }
    }
}

extension OCRStatus {
    var badgeTone: MooLogStatusBadge.Tone {
        switch self {
        case .done: .success
        case .processing, .pending: .warning
        case .failed: .danger
        }
    }
}
