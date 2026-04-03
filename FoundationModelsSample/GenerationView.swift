// GenerationView.swift
// 機能: 文章生成
// API: LanguageModelSession(instructions:) + streamResponse(to:)

import SwiftUI
import UIKit
import FoundationModels

struct GenerationView: View {
    @State private var topic = ""
    @State private var outputText = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var style = WritingStyle.businessEmail
    @State private var selectedPreset: String? = nil

    enum WritingStyle: String, CaseIterable, Identifiable {
        case businessEmail  = "ビジネスメール"
        case blogPost       = "ブログ記事"
        case socialMedia    = "SNS投稿"
        case pressRelease   = "プレスリリース"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .businessEmail: return "envelope.fill"
            case .blogPost:      return "doc.richtext.fill"
            case .socialMedia:   return "bubble.left.and.bubble.right.fill"
            case .pressRelease:  return "newspaper.fill"
            }
        }

        var instructions: String {
            switch self {
            case .businessEmail:
                return "あなたは日本語のビジネスメールの専門家です。丁寧で簡潔、かつプロフェッショナルなメール文章を作成してください。適切な敬語を使い、宛名・本文・締めを含めた形式にしてください。"
            case .blogPost:
                return "あなたは人気ブロガーです。読みやすく、情報豊かで魅力的なブログ記事を書いてください。見出しと段落を使い、読者の興味を引く文章にしてください。"
            case .socialMedia:
                return "あなたはSNSマーケターです。エンゲージメントが高く、シェアされやすい投稿文を作成してください。絵文字を適切に使い、ハッシュタグも含めてください。"
            case .pressRelease:
                return "あなたは広報の専門家です。プロフェッショナルなプレスリリースを作成してください。見出し・リード文・本文・会社概要の構成にしてください。"
            }
        }

        var promptTemplate: String {
            switch self {
            case .businessEmail:  return "次のテーマでビジネスメールを作成してください: "
            case .blogPost:       return "次のテーマでブログ記事を作成してください: "
            case .socialMedia:    return "次のテーマでSNS投稿を作成してください: "
            case .pressRelease:   return "次のテーマでプレスリリースを作成してください: "
            }
        }
    }

    private let presets = ["新製品リリース", "イベント告知", "AI技術の活用", "チーム紹介", "サービス更新"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    FeatureHeaderView(
                        icon: "sparkles",
                        color: .purple,
                        title: "文章生成",
                        description: "テーマとスタイルを指定して文章を自動生成",
                        apiNote: "streamResponse(to:) + instructions"
                    )

                    // スタイル選択
                    VStack(alignment: .leading, spacing: 10) {
                        Label("スタイル", systemImage: "paintbrush.pointed.fill")
                            .font(.headline)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                            ForEach(WritingStyle.allCases) { s in
                                StyleButton(writingStyle: s, isSelected: style == s) {
                                    style = s
                                    outputText = ""
                                }
                            }
                        }
                    }

                    // プリセット
                    VStack(alignment: .leading, spacing: 8) {
                        Label("テーマのプリセット", systemImage: "tag.fill")
                            .font(.headline)
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(presets, id: \.self) { preset in
                                    Button(preset) {
                                        topic = preset
                                        selectedPreset = preset
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.small)
                                    .tint(selectedPreset == preset ? .purple : .secondary)
                                }
                            }
                            .padding(.horizontal, 1)
                        }
                    }

                    // カスタムテーマ入力
                    VStack(alignment: .leading, spacing: 8) {
                        Label("テーマ（自由入力）", systemImage: "pencil")
                            .font(.headline)
                        HStack {
                            TextField("例: 新製品のAI機能について", text: $topic)
                                .textFieldStyle(.plain)
                                .padding(10)
                                .background(Color(uiColor: UIColor.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                                .onChange(of: topic) { _, _ in
                                    selectedPreset = presets.contains(topic) ? topic : nil
                                }
                            if !topic.isEmpty {
                                Button {
                                    topic = ""
                                    selectedPreset = nil
                                } label: {
                                    Image(systemName: "xmark.circle.fill")
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }

                    RunButton(
                        title: "生成する",
                        icon: "sparkles",
                        isProcessing: isProcessing,
                        color: .purple,
                        action: generate
                    )
                    .disabled(topic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    OutputCard(
                        title: "\(style.rawValue)の生成結果",
                        content: outputText,
                        isStreaming: isProcessing,
                        accentColor: .purple
                    )

                    if let error = errorMessage {
                        ErrorBanner(message: error)
                    }

                    CodeSnippetView(code: codeSnippet)
                }
                .padding()
            }
            .navigationTitle("文章生成")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func generate() {
        isProcessing = true
        outputText = ""
        errorMessage = nil

        Task {
            do {
                // instructions でスタイル・フォーマットを制御
                let session = LanguageModelSession(instructions: style.instructions)
                let prompt = style.promptTemplate + topic
                for try await partial in session.streamResponse(to: prompt) {
                    outputText = partial.content
                }
            } catch {
                errorMessage = error.localizedDescription
            }
            isProcessing = false
        }
    }
}

// MARK: - Style Button

private struct StyleButton: View {
    let writingStyle: GenerationView.WritingStyle
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: writingStyle.icon)
                    .font(.subheadline)
                Text(writingStyle.rawValue)
                    .font(.subheadline.weight(.medium))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(isSelected ? Color.purple : Color(uiColor: UIColor.secondarySystemBackground))
            .foregroundStyle(isSelected ? .white : .primary)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(isSelected ? Color.purple : Color(uiColor: UIColor.separator), lineWidth: 1)
            )
        }
    }
}

// MARK: - Code Snippet

private let codeSnippet = """
import FoundationModels

// instructions でスタイル・フォーマットを細かく制御
let session = LanguageModelSession(
    instructions: \"あなたはビジネスメールの専門家です...\"
)

// テーマを渡してストリーミング生成
let prompt = \"新製品リリースについてビジネスメールを作成してください\"
for try await partial in session.streamResponse(to: prompt) {
    outputText = partial.content
}
"""
