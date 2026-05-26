//
//  OnboardingView.swift
//  MooLog
//

import SwiftUI

struct OnboardingView: View {
    var onConfigureAPIKey: () -> Void
    var onSkip: () -> Void

    @State private var step = 0

    private let steps: [OnboardingStep] = [
        OnboardingStep(
            icon: "doc.text.magnifyingglass",
            title: "欢迎使用 MooLog",
            message: "将会议记录、聊天记录与截图快速整理为结构化简报，并用 AI 助手总结与对比。",
            bullets: [
                "以 .mlg 工作区文件管理多个项目",
                "支持文本粘贴与图片 OCR 识别",
                "按周次浏览与归档素材",
            ]
        ),
        OnboardingStep(
            icon: "sparkles",
            title: "配置大模型 API Key",
            message: "AI 整理与助手功能需要您自备 API Key。MooLog 支持 DeepSeek、OpenAI 及多种 OpenAI 兼容服务商。",
            bullets: [
                "采集素材时自动整理为 Markdown",
                "AI 助手可总结、对比与修正",
                "未配置时仍可录入与存储素材",
            ]
        ),
        OnboardingStep(
            icon: "lock.shield.fill",
            title: "密钥保存在本机",
            message: "API Key 使用系统钥匙串加密存储，仅保存在您的设备上，不会上传至第三方。",
            bullets: [
                "调用大模型时内容会发送至所选服务商",
                "请在设置中测试连接后再开始使用",
                "请勿上传敏感或保密信息",
            ]
        ),
    ]

    private var isLastStep: Bool {
        step == steps.count - 1
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                Button("跳过") {
                    onSkip()
                }
                .mooLogGlassButtonStyle()
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)

            Spacer()

            stepContent(steps[step])
                .padding(.horizontal, 32)
                .animation(.easeInOut(duration: 0.25), value: step)

            Spacer()

            pageIndicator
                .padding(.bottom, 20)

            bottomActions
                .padding(.horizontal, 32)
                .padding(.bottom, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.background)
        #if os(macOS)
        .frame(width: 560, height: 560)
        #endif
    }

    @ViewBuilder
    private func stepContent(_ step: OnboardingStep) -> some View {
        VStack(spacing: 24) {
            Image(systemName: step.icon)
                .font(.system(size: 56))
                .foregroundStyle(.tint)
                .symbolRenderingMode(.hierarchical)

            VStack(spacing: 12) {
                Text(step.title)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)

                Text(step.message)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 420)
            }

            if let bullets = step.bullets {
                MooLogContentCard {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(bullets, id: \.self) { bullet in
                            Label(bullet, systemImage: "checkmark.circle.fill")
                                .font(.subheadline)
                                .foregroundStyle(.primary)
                                .symbolRenderingMode(.hierarchical)
                                .labelStyle(.titleAndIcon)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxWidth: 440)
            }
        }
    }

    private var pageIndicator: some View {
        HStack(spacing: 8) {
            ForEach(steps.indices, id: \.self) { index in
                Capsule()
                    .fill(index == step ? Color.accentColor : Color.secondary.opacity(0.25))
                    .frame(width: index == step ? 20 : 8, height: 8)
                    .animation(.easeInOut(duration: 0.2), value: step)
            }
        }
    }

    @ViewBuilder
    private var bottomActions: some View {
        if isLastStep {
            VStack(spacing: 12) {
                Button(action: onConfigureAPIKey) {
                    Label("配置 API Key", systemImage: "key.fill")
                        .frame(minWidth: 240)
                }
                .mooLogGlassProminentButtonStyle()
                .controlSize(.large)

                Button("稍后再说") {
                    onSkip()
                }
                .mooLogGlassButtonStyle()
            }
        } else {
            HStack(spacing: 12) {
                if step > 0 {
                    Button("上一步") {
                        step -= 1
                    }
                    .mooLogGlassButtonStyle()
                }

                Spacer()

                Button("下一步") {
                    step += 1
                }
                .mooLogGlassProminentButtonStyle()
            }
        }
    }
}

private struct OnboardingStep {
    let icon: String
    let title: String
    let message: String
    var bullets: [String]?
}

#Preview {
    OnboardingView(
        onConfigureAPIKey: {},
        onSkip: {}
    )
}
