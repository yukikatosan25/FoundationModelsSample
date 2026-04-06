// ExtractionView.swift
// 機能: 情報抽出（エンティティ抽出 / 日時抽出）
// API: @Generable による構造化情報抽出

import SwiftUI
import UIKit
import FoundationModels

// MARK: - Generable Models

@Generable
struct EntityExtractionResult {
    var persons: [String]
    var organizations: [String]
    var locations: [String]
    var products: [String]
}

@Generable
struct DateTimeExtractionResult {
    var dates: [String]
    var times: [String]
    var durations: [String]
    var relativeExpressions: [String]
}

// MARK: - Top-level View

struct ExtractionView: View {
    @State private var segment = Segment.entity

    enum Segment: String, CaseIterable {
        case entity   = "エンティティ抽出"
        case datetime = "日時抽出"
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
                case .entity:   EntitySectionView()
                case .datetime: DateTimeSectionView()
                }
            }
            .navigationTitle("情報抽出")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Entity Extraction

private struct EntitySectionView: View {
    @State private var inputText = "田中太郎さんはApple株式会社のiPhone 16 Proを使用しており、東京オフィスと大阪支社を行き来しながら、GoogleとMicrosoftとのパートナーシップ交渉を担当しています。"
    @State private var result: EntityExtractionResult?
    @State private var isProcessing = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeaderView(
                    icon: "person.text.rectangle",
                    color: .teal,
                    title: "エンティティ抽出",
                    description: "人名・組織・場所・製品を自動抽出します",
                    apiNote: "@Generable + respond(to:generating:)"
                )

                inputSection
                RunButton(title: "抽出する", icon: "magnifyingglass", isProcessing: isProcessing, color: .teal, action: extract)
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let result { EntityResultView(result: result) }
                if isProcessing { processingCard(text: "エンティティを抽出中...") }
                if let error = errorMessage { ErrorBanner(message: error) }

                CodeSnippetView(code: """
@Generable
struct EntityExtractionResult {
    var persons: [String]
    var organizations: [String]
    var locations: [String]
    var products: [String]
}

let response = try await session.respond(
    to: prompt,
    generating: EntityExtractionResult.self
)
let result = response.content  // 型安全に各カテゴリへアクセス
""")
            }
            .padding()
        }
    }

    private var inputSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("入力テキスト", systemImage: "text.alignleft").font(.headline)
                Spacer()
                Button("サンプルに戻す") { inputText = "田中太郎さんはApple株式会社のiPhone 16 Proを使用しており、東京オフィスと大阪支社を行き来しながら、GoogleとMicrosoftとのパートナーシップ交渉を担当しています。" }
                    .font(.caption).foregroundStyle(.secondary)
            }
            TextEditor(text: $inputText)
                .frame(minHeight: 120).padding(8)
                .background(Color(uiColor: UIColor.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 10))
        }
    }

    private func extract() {
        isProcessing = true
        result = nil
        errorMessage = nil
        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "あなたは固有表現抽出（NER）の専門家です。テキストから人名・組織名・地名・製品名を正確に抽出してください。"
                )
                let response = try await session.respond(
                    to: "以下のテキストからエンティティを抽出してください:\n\n\(inputText)",
                    generating: EntityExtractionResult.self
                )
                result = response.content
            } catch { errorMessage = error.localizedDescription }
            isProcessing = false
        }
    }
}

private struct EntityResultView: View {
    let result: EntityExtractionResult

    var categories: [(label: String, icon: String, color: Color, items: [String])] {
        [
            ("人名", "person.fill", .teal, result.persons),
            ("組織", "building.2.fill", .blue, result.organizations),
            ("場所", "mappin.and.ellipse", .red, result.locations),
            ("製品", "cube.box.fill", .orange, result.products),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(categories, id: \.label) { cat in
                if !cat.items.isEmpty {
                    EntityCategoryRow(
                        label: cat.label,
                        icon: cat.icon,
                        color: cat.color,
                        items: cat.items
                    )
                }
            }

            if result.persons.isEmpty && result.organizations.isEmpty &&
               result.locations.isEmpty && result.products.isEmpty {
                OutputCard(title: "抽出結果", content: "抽出できるエンティティが見つかりませんでした。", isStreaming: false, accentColor: .teal)
            }
        }
    }
}

private struct EntityCategoryRow: View {
    let label: String
    let icon: String
    let color: Color
    let items: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("\(label) (\(items.count)件)", systemImage: icon)
                .font(.headline).foregroundStyle(color)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                        .font(.subheadline)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(color.opacity(0.12))
                        .foregroundStyle(color)
                        .clipShape(Capsule())
                }
            }
        }
        .padding()
        .background(Color(uiColor: UIColor.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - DateTime Extraction

private struct DateTimeSectionView: View {
    @State private var inputText = "来週月曜日の午後3時に会議を設定しました。プロジェクトの締め切りは2026年5月31日です。準備期間として約2週間を見込んでいます。昨日から資料作成を始め、3日後には完成させる予定です。"
    @State private var result: DateTimeExtractionResult?
    @State private var isProcessing = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeaderView(
                    icon: "calendar.badge.clock",
                    color: .purple,
                    title: "日時抽出",
                    description: "テキストから日付・時刻・期間を抽出します",
                    apiNote: "@Generable + respond(to:generating:)"
                )

                VStack(alignment: .leading, spacing: 8) {
                    Label("入力テキスト", systemImage: "text.alignleft").font(.headline)
                    TextEditor(text: $inputText)
                        .frame(minHeight: 120).padding(8)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                RunButton(title: "抽出する", icon: "calendar.badge.clock", isProcessing: isProcessing, color: .purple, action: extract)
                    .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let result { DateTimeResultView(result: result) }
                if isProcessing { processingCard(text: "日時情報を抽出中...") }
                if let error = errorMessage { ErrorBanner(message: error) }
            }
            .padding()
        }
    }

    private func extract() {
        isProcessing = true
        result = nil
        errorMessage = nil
        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "あなたは日時情報抽出の専門家です。テキストから日付・時刻・期間・相対的な時間表現を正確に抽出してください。"
                )
                let response = try await session.respond(
                    to: "以下のテキストから日時情報を抽出してください:\n\n\(inputText)",
                    generating: DateTimeExtractionResult.self
                )
                result = response.content
            } catch { errorMessage = error.localizedDescription }
            isProcessing = false
        }
    }
}

private struct DateTimeResultView: View {
    let result: DateTimeExtractionResult

    var categories: [(label: String, icon: String, color: Color, items: [String])] {
        [
            ("日付", "calendar", .purple, result.dates),
            ("時刻", "clock.fill", .blue, result.times),
            ("期間", "arrow.left.and.right", .orange, result.durations),
            ("相対表現", "clock.arrow.circlepath", .teal, result.relativeExpressions),
        ]
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(categories, id: \.label) { cat in
                if !cat.items.isEmpty {
                    EntityCategoryRow(label: cat.label, icon: cat.icon, color: cat.color, items: cat.items)
                }
            }
        }
    }
}

// MARK: - Shared Helper

private func processingCard(text: String) -> some View {
    HStack(spacing: 10) {
        ProgressView()
        Text(text).font(.subheadline).foregroundStyle(.secondary)
    }
    .padding().frame(maxWidth: .infinity)
    .background(Color(uiColor: UIColor.secondarySystemBackground))
    .clipShape(RoundedRectangle(cornerRadius: 12))
}
