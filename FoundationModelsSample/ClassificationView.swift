// ClassificationView.swift
// 機能: 分類（センチメント分析 / カテゴリ分類）
// API: @Generable による構造化分類結果

import SwiftUI
import UIKit
import FoundationModels

// MARK: - Generable Models

@Generable
enum SentimentType {
    case positive
    case negative
    case neutral
    case mixed
}

@Generable
struct SentimentResult {
    var sentiment: SentimentType
    var confidenceLevel: String   // 高 / 中 / 低
    var reason: String
    var keyPhrases: [String]
}

@Generable
struct CategoryResult {
    var category: String
    var confidence: String        // 高 / 中 / 低
    var reason: String
    var alternativeCategories: [String]
}

// MARK: - Top-level View

struct ClassificationView: View {
    @State private var segment = Segment.sentiment

    enum Segment: String, CaseIterable {
        case sentiment = "センチメント分析"
        case category  = "カテゴリ分類"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("セグメント", selection: $segment) {
                    ForEach(Segment.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding()

                switch segment {
                case .sentiment: SentimentSectionView()
                case .category:  CategorySectionView()
                }
            }
            .navigationTitle("分類")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Sentiment Analysis

private struct SentimentSectionView: View {
    @State private var inputText = "今日の会議は予想以上にうまくいきました！チームの雰囲気も良く、新しいアイデアがたくさん出て、プロジェクトの方向性が明確になりました。ただ、スケジュールがタイトなのが少し心配です。"
    @State private var result: SentimentResult?
    @State private var isProcessing = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeaderView(
                    icon: "face.smiling",
                    color: .pink,
                    title: "センチメント分析",
                    description: "テキストの感情・ムードを判定します",
                    apiNote: "@Generable enum + respond(to:generating:)"
                )

                VStack(alignment: .leading, spacing: 8) {
                    Label("分析するテキスト", systemImage: "text.alignleft").font(.headline)
                    TextEditor(text: $inputText)
                        .frame(minHeight: 120)
                        .padding(8)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                RunButton(title: "分析する", icon: "face.smiling", isProcessing: isProcessing, color: .pink, action: analyze)
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let result {
                    SentimentResultView(result: result)
                }
                if isProcessing {
                    processingCard(text: "感情を分析中...")
                }
                if let error = errorMessage {
                    ErrorBanner(message: error)
                }

                CodeSnippetView(code: """
import FoundationModels

// @Generable enum でモデルの出力を型で制約する
@Generable
enum SentimentType { case positive, negative, neutral, mixed }

@Generable
struct SentimentResult {
    var sentiment: SentimentType
    var confidenceLevel: String
    var reason: String
    var keyPhrases: [String]
}

let response = try await session.respond(
    to: prompt, generating: SentimentResult.self
)
let result: SentimentResult = response.content
""")
            }
            .padding()
        }
    }

    private func analyze() {
        isProcessing = true
        result = nil
        errorMessage = nil
        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "あなたはテキスト感情分析の専門家です。与えられたテキストの感情を正確に判定してください。"
                )
                let response = try await session.respond(
                    to: "以下のテキストの感情を分析してください:\n\n\(inputText)",
                    generating: SentimentResult.self
                )
                result = response.content
            } catch { errorMessage = error.localizedDescription }
            isProcessing = false
        }
    }
}

private struct SentimentResultView: View {
    let result: SentimentResult

    var label: (text: String, color: Color) {
        switch result.sentiment {
        case .positive: return ("ポジティブ", .green)
        case .negative: return ("ネガティブ", .red)
        case .neutral:  return ("中立", .gray)
        case .mixed:    return ("混在", .orange)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // バッジ＋理由
            HStack(spacing: 12) {
                Text(label.text)
                    .font(.title2.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(label.color.gradient).clipShape(Capsule())
                VStack(alignment: .leading, spacing: 2) {
                    Text("信頼度: \(result.confidenceLevel)").font(.subheadline)
                    Text(result.reason).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: UIColor.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            // キーフレーズ
            if !result.keyPhrases.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("キーフレーズ", systemImage: "tag.fill").font(.headline)
                    TagsView(tags: result.keyPhrases, color: label.color)
                }
                .padding()
                .background(Color(uiColor: UIColor.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }
}

// MARK: - Category Classification

private struct CategorySectionView: View {
    @State private var inputText = "AppleはWWDC 2025でFoundationModelsフレームワークを発表しました。このフレームワークにより、開発者はオンデバイスのAI機能をiOSアプリに簡単に統合できるようになります。"
    @State private var categoriesInput = "テクノロジー, ビジネス, エンタメ, スポーツ, 政治, 科学, 健康, 教育"
    @State private var result: CategoryResult?
    @State private var isProcessing = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeaderView(
                    icon: "tag.fill",
                    color: .indigo,
                    title: "カテゴリ分類",
                    description: "テキストを指定したカテゴリに分類します",
                    apiNote: "@Generable + respond(to:generating:)"
                )

                VStack(alignment: .leading, spacing: 8) {
                    Label("分類するテキスト", systemImage: "text.alignleft").font(.headline)
                    TextEditor(text: $inputText)
                        .frame(minHeight: 120).padding(8)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Label("カテゴリ（カンマ区切り）", systemImage: "list.bullet").font(.headline)
                    TextField("例: テクノロジー, ビジネス, ...", text: $categoriesInput)
                        .padding(10)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                RunButton(title: "分類する", icon: "tag.fill", isProcessing: isProcessing, color: .indigo, action: classify)
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let result {
                    CategoryResultView(result: result)
                }
                if isProcessing {
                    processingCard(text: "カテゴリを判定中...")
                }
                if let error = errorMessage {
                    ErrorBanner(message: error)
                }
            }
            .padding()
        }
    }

    private func classify() {
        isProcessing = true
        result = nil
        errorMessage = nil
        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "あなたはテキスト分類の専門家です。与えられたカテゴリリストの中から最も適切なものを選んでください。"
                )
                let prompt = "カテゴリリスト: \(categoriesInput)\n\nテキスト:\n\(inputText)\n\nこのテキストを上記カテゴリに分類してください。"
                let response = try await session.respond(to: prompt, generating: CategoryResult.self)
                result = response.content
            } catch { errorMessage = error.localizedDescription }
            isProcessing = false
        }
    }
}

private struct CategoryResultView: View {
    let result: CategoryResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text(result.category)
                    .font(.title2.bold()).foregroundStyle(.white)
                    .padding(.horizontal, 16).padding(.vertical, 8)
                    .background(Color.indigo.gradient).clipShape(Capsule())
                VStack(alignment: .leading, spacing: 2) {
                    Text("信頼度: \(result.confidence)").font(.subheadline)
                    Text(result.reason).font(.caption).foregroundStyle(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: UIColor.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            if !result.alternativeCategories.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Label("候補カテゴリ", systemImage: "list.number").font(.headline)
                    TagsView(tags: result.alternativeCategories, color: .indigo)
                }
                .padding()
                .background(Color(uiColor: UIColor.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
        }
    }
}

// MARK: - Shared Helpers

private func processingCard(text: String) -> some View {
    HStack(spacing: 10) {
        ProgressView()
        Text(text).font(.subheadline).foregroundStyle(.secondary)
    }
    .padding().frame(maxWidth: .infinity)
    .background(Color(uiColor: UIColor.secondarySystemBackground))
    .clipShape(RoundedRectangle(cornerRadius: 12))
}

private struct TagsView: View {
    let tags: [String]
    let color: Color

    var body: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 70), spacing: 8)],
            alignment: .leading, spacing: 8
        ) {
            ForEach(tags, id: \.self) { tag in
                Text(tag)
                    .font(.caption)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(color.opacity(0.15))
                    .foregroundStyle(color)
                    .clipShape(Capsule())
            }
        }
    }
}
