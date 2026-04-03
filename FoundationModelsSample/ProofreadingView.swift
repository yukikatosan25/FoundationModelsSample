// ProofreadingView.swift
// 機能: テキスト校正
// API: @Generable による構造化出力 + respond(to:generating:)

import SwiftUI
import UIKit
import FoundationModels

// MARK: - 構造化出力モデル
// @Generable を使うと、モデルが型に沿った JSON を生成する

@Generable
struct ProofreadResult {
    /// 誤りを修正した完成形のテキスト
    var correctedText: String
    /// 修正した箇所の説明リスト（例: 「会議にに → 会議に（重複削除）」）
    var corrections: [String]
    /// 全体的なフィードバック
    var overallFeedback: String
}

// MARK: - View

struct ProofreadingView: View {
    @State private var inputText = sampleTextWithErrors
    @State private var result: ProofreadResult?
    @State private var isProcessing = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    FeatureHeaderView(
                        icon: "checkmark.seal",
                        color: .orange,
                        title: "テキスト校正",
                        description: "@Generable で構造化された修正結果を取得",
                        apiNote: "respond(to:generating:)"
                    )

                    // 入力
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("校正するテキスト", systemImage: "text.alignleft")
                                .font(.headline)
                            Spacer()
                            Button("サンプルに戻す") {
                                inputText = sampleTextWithErrors
                                result = nil
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        TextEditor(text: $inputText)
                            .frame(minHeight: 140)
                            .padding(8)
                            .background(Color(uiColor: UIColor.secondarySystemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }

                    RunButton(
                        title: "校正する",
                        icon: "checkmark.seal",
                        isProcessing: isProcessing,
                        color: .orange,
                        action: proofread
                    )
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    // 結果表示
                    if let result {
                        ProofreadResultView(original: inputText, result: result)
                    } else if !isProcessing {
                        OutputCard(
                            title: "校正結果",
                            content: "",
                            isStreaming: false,
                            accentColor: .orange
                        )
                    }

                    if isProcessing {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("構造化データを生成中...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    if let error = errorMessage {
                        ErrorBanner(message: error)
                    }

                    CodeSnippetView(code: codeSnippet)
                }
                .padding()
            }
            .navigationTitle("校正")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private func proofread() {
        isProcessing = true
        result = nil
        errorMessage = nil

        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "あなたはプロの日本語校正者です。テキストの誤りを正確に指摘・修正してください。"
                )
                let prompt = """
                次の日本語テキストを校正してください。

                テキスト:
                \(inputText)

                要件:
                - correctedText: すべての誤りを修正した完全なテキスト
                - corrections: 各修正箇所の説明（「誤り → 修正（理由）」の形式で）
                - overallFeedback: テキスト全体への簡潔なフィードバック
                """
                // respond(to:generating:) で型安全な構造化出力を取得
                let response = try await session.respond(to: prompt, generating: ProofreadResult.self)
                result = response.content
            } catch {
                errorMessage = error.localizedDescription
            }
            isProcessing = false
        }
    }
}

// MARK: - Proofread Result View

private struct ProofreadResultView: View {
    let original: String
    let result: ProofreadResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {

            // 校正後テキスト
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("校正後のテキスト", systemImage: "checkmark.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.orange)
                    Spacer()
                    Button {
                        UIPasteboard.general.string = result.correctedText
                    } label: {
                        Label("コピー", systemImage: "doc.on.doc")
                            .font(.caption)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.mini)
                    .tint(.orange)
                }
                Text(result.correctedText)
                    .font(.body)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding()
            .background(Color(uiColor: UIColor.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            // 修正箇所リスト
            if !result.corrections.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("修正箇所 (\(result.corrections.count)件)", systemImage: "list.bullet.clipboard")
                        .font(.headline)
                        .foregroundStyle(.orange)

                    ForEach(result.corrections, id: \.self) { correction in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "arrow.triangle.2.circlepath.circle.fill")
                                .foregroundStyle(.orange)
                                .font(.subheadline)
                            Text(correction)
                                .font(.subheadline)
                        }
                        .padding(.vertical, 2)
                        if correction != result.corrections.last {
                            Divider()
                        }
                    }
                }
                .padding()
                .background(Color(uiColor: UIColor.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }

            // 全体フィードバック
            VStack(alignment: .leading, spacing: 6) {
                Label("全体フィードバック", systemImage: "bubble.left.fill")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Text(result.overallFeedback)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .background(Color(uiColor: UIColor.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

// MARK: - Sample Data & Code Snippet

private let sampleTextWithErrors = """
今日は会議にに参加しました。プレゼンテーションはとても上手でした。\
私たちのチームは新しいプロジェクトについて話し合いいました。\
来週の月曜日までに計画書を提出するこをことになっています。\
全員が同意し、作業を分担しました。
"""

private let codeSnippet = """
import FoundationModels

// @Generable で構造化出力モデルを定義
@Generable
struct ProofreadResult {
    var correctedText: String
    var corrections: [String]
    var overallFeedback: String
}

let session = LanguageModelSession(instructions: "...")

// respond(to:generating:) で型安全に構造化データを取得
let response = try await session.respond(
    to: prompt,
    generating: ProofreadResult.self
)
let result: ProofreadResult = response.content
"""
