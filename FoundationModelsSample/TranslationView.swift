// TranslationView.swift
// 機能: テキスト翻訳
// API: LanguageModelSession(instructions:) + streamResponse(to:)

import SwiftUI
import UIKit
import FoundationModels

struct TranslationView: View {
    @State private var inputText = ""
    @State private var outputText = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var direction = TranslationDirection.jaToEn

    enum TranslationDirection: String, CaseIterable, Identifiable {
        case jaToEn = "日本語 → English"
        case enToJa = "English → 日本語"

        var id: String { rawValue }

        var sampleText: String {
            switch self {
            case .jaToEn:
                return "来週の月曜日に新製品の発表会を予定しております。ご多忙とは存じますが、ぜひご参加いただけますと幸いです。詳細については別途ご連絡させていただきます。"
            case .enToJa:
                return "We are excited to announce the launch of our new AI-powered product. It features on-device machine learning capabilities, ensuring complete privacy for all users. No data ever leaves your device."
            }
        }

        var instructions: String {
            switch self {
            case .jaToEn:
                return "You are a professional Japanese-to-English translator. Translate the given text accurately and naturally into English. Preserve the tone and formality of the original."
            case .enToJa:
                return "あなたはプロの英日翻訳者です。与えられた英文を自然で正確な日本語に翻訳してください。原文のトーンと丁寧さを維持してください。"
            }
        }

        var prompt: String {
            switch self {
            case .jaToEn: return "次の日本語テキストを英語に翻訳してください:"
            case .enToJa: return "Translate the following English text to Japanese:"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {

                    FeatureHeaderView(
                        icon: "globe",
                        color: .green,
                        title: "テキスト翻訳",
                        description: "日本語と英語を相互翻訳します",
                        apiNote: "LanguageModelSession(instructions:)"
                    )

                    // 翻訳方向
                    VStack(alignment: .leading, spacing: 8) {
                        Label("翻訳方向", systemImage: "arrow.left.arrow.right")
                            .font(.headline)
                        Picker("翻訳方向", selection: $direction) {
                            ForEach(TranslationDirection.allCases) { dir in
                                Text(dir.rawValue).tag(dir)
                            }
                        }
                        .pickerStyle(.segmented)
                        .onChange(of: direction) {
                            inputText = direction.sampleText
                            outputText = ""
                            errorMessage = nil
                        }
                    }

                    // 入力
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Label("入力テキスト", systemImage: "text.alignleft")
                                .font(.headline)
                            Spacer()
                            Button("サンプルを読み込む") {
                                inputText = direction.sampleText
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
                        title: "翻訳する",
                        icon: "globe",
                        isProcessing: isProcessing,
                        color: .green,
                        action: translate
                    )
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    OutputCard(
                        title: "翻訳結果",
                        content: outputText,
                        isStreaming: isProcessing,
                        accentColor: .green
                    )

                    if let error = errorMessage {
                        ErrorBanner(message: error)
                    }

                    CodeSnippetView(code: codeSnippet)
                }
                .padding()
            }
            .navigationTitle("翻訳")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if inputText.isEmpty {
                    inputText = direction.sampleText
                }
            }
        }
    }

    private func translate() {
        isProcessing = true
        outputText = ""
        errorMessage = nil

        Task {
            do {
                // instructions で翻訳者としての振る舞いを指定
                let session = LanguageModelSession(instructions: direction.instructions)
                let prompt = "\(direction.prompt)\n\n\(inputText)"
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

// MARK: - Code Snippet

private let codeSnippet = """
import FoundationModels

// instructions でモデルの役割・振る舞いを指定
let session = LanguageModelSession(
    instructions: \"You are a professional translator...\"
)

for try await partial in session.streamResponse(to: prompt) {
    outputText = partial.content
}
"""
