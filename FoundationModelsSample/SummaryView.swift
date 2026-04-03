// SummaryView.swift
// 機能: テキスト要約
// API: LanguageModelSession.streamResponse(to:)

import SwiftUI
import UIKit
import FoundationModels

struct SummaryView: View {
    @State private var inputText = sampleText
    @State private var outputText = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var summaryStyle = SummaryStyle.medium

    enum SummaryStyle: String, CaseIterable, Identifiable {
        case short   = "短め (1〜2文)"
        case medium  = "標準 (3〜4文)"
        case bullets = "箇条書き"

        var id: String { rawValue }

        var prompt: String {
            switch self {
            case .short:   return "1〜2文で簡潔に要約してください。"
            case .medium:  return "3〜4文で要点を押さえて要約してください。"
            case .bullets: return "重要なポイントを箇条書き（•）で3〜5個にまとめてください。"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    FeatureHeaderView(
                        icon: "doc.text.magnifyingglass",
                        color: .blue,
                        title: "テキスト要約",
                        description: "長い文章を短く整理します",
                        apiNote: "streamResponse(to:)"
                    )

                    // 要約スタイル
                    VStack(alignment: .leading, spacing: 8) {
                        Label("要約スタイル", systemImage: "slider.horizontal.3")
                            .font(.headline)
                        Picker("スタイル", selection: $summaryStyle) {
                            ForEach(SummaryStyle.allCases) { style in
                                Text(style.rawValue).tag(style)
                            }
                        }
                        .pickerStyle(.segmented)
                    }

                    // 入力
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("入力テキスト", systemImage: "text.alignleft")
                                .font(.headline)
                            Spacer()
                            Button("サンプルに戻す") {
                                inputText = sampleText
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        TextEditor(text: $inputText)
                            .frame(minHeight: 160)
                            .padding(8)
                            .background(Color(uiColor: UIColor.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    RunButton(
                        title: "要約する",
                        icon: "sparkles",
                        isProcessing: isProcessing,
                        color: .blue,
                        action: summarize
                    )
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    OutputCard(
                        title: "要約結果",
                        content: outputText,
                        isStreaming: isProcessing,
                        accentColor: .blue
                    )

                    if let error = errorMessage {
                        ErrorBanner(message: error)
                    }

                    CodeSnippetView(code: codeSnippet)
                }
                .padding()
            }
            .navigationTitle("要約")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func summarize() {
        isProcessing = true
        outputText = ""
        errorMessage = nil

        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "あなたは優秀な文章要約者です。日本語で簡潔かつ正確に要約してください。"
                )
                let prompt = "以下のテキストを\(summaryStyle.prompt)\n\n\(inputText)"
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

// MARK: - Sample Data & Code Snippet

private let sampleText = """
近年、人工知能（AI）技術の急速な進歩により、私たちの社会は大きく変化しつつあります。\
特に、大規模言語モデル（LLM）の登場により、自然言語処理の精度が飛躍的に向上し、\
翻訳・文章生成・質問応答など多様なタスクが自動化されるようになりました。\
Apple は WWDC 2025 で FoundationModels フレームワークを発表し、\
オンデバイスで動作するAI機能をiOSアプリに簡単に組み込めるようになりました。\
このフレームワークはプライバシーを重視した設計で、ユーザーデータがデバイス外に送信されることなく、\
高性能なAI処理を実現します。開発者はわずか数行のコードで、\
テキスト要約・翻訳・校正・文章生成などの機能をアプリに統合できます。
"""

private let codeSnippet = """
import FoundationModels

let session = LanguageModelSession(
    instructions: "あなたは優秀な文章要約者です。"
)

for try await partial in session.streamResponse(to: prompt) {
    outputText = partial.content  // ストリーミング更新
}
"""
