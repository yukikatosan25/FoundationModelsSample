// ContentGenerationView.swift
// 機能: コンテンツ生成（レシピ / アイデア / コード生成）
// API: @Generable 構造化出力 + ストリーミング

import SwiftUI
import UIKit
import FoundationModels

// MARK: - Generable Models

@Generable
struct RecipeResult {
    var dishName: String
    var servings: String
    var cookingTime: String
    var ingredients: [String]
    var steps: [String]
    var tips: String
}

@Generable
struct IdeasResult {
    var ideas: [String]
    var topRecommendation: String
    var reasoning: String
}

// MARK: - Top-level View

struct ContentGenerationView: View {
    @State private var segment = Segment.recipe

    enum Segment: String, CaseIterable {
        case recipe = "レシピ"
        case ideas  = "アイデア"
        case code   = "コード生成"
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
                case .recipe: RecipeSectionView()
                case .ideas:  IdeasSectionView()
                case .code:   CodeGenerationSectionView()
                }
            }
            .navigationTitle("コンテンツ生成")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Recipe Generation

private struct RecipeSectionView: View {
    @State private var input = ""
    @State private var inputMode = InputMode.ingredients
    @State private var result: RecipeResult?
    @State private var isProcessing = false
    @State private var errorMessage: String?

    enum InputMode: String, CaseIterable {
        case ingredients = "食材から"
        case dishName    = "料理名から"
    }

    var placeholder: String {
        inputMode == .ingredients
            ? "例: 鶏もも肉、玉ねぎ、トマト缶、にんにく"
            : "例: カルボナーラ、肉じゃが、ガパオライス"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeaderView(
                    icon: "fork.knife",
                    color: .orange,
                    title: "レシピ生成",
                    description: "食材や料理名からレシピを自動生成します",
                    apiNote: "@Generable RecipeResult + respond(to:generating:)"
                )

                VStack(alignment: .leading, spacing: 8) {
                    Label("入力モード", systemImage: "slider.horizontal.3").font(.headline)
                    Picker("モード", selection: $inputMode) {
                        ForEach(InputMode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Label(inputMode.rawValue, systemImage: "pencil").font(.headline)
                    TextField(placeholder, text: $input)
                        .padding(10)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                RunButton(title: "レシピを生成", icon: "fork.knife", isProcessing: isProcessing, color: .orange, action: generate)
                    .disabled(input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let result { RecipeResultView(result: result) }
                if isProcessing { processingCard(text: "レシピを生成中...") }
                if let error = errorMessage { ErrorBanner(message: error) }

                CodeSnippetView(code: """
@Generable
struct RecipeResult {
    var dishName: String
    var servings: String
    var cookingTime: String
    var ingredients: [String]
    var steps: [String]
    var tips: String
}

let response = try await session.respond(
    to: prompt, generating: RecipeResult.self
)
// 構造化データとして各フィールドに直接アクセス可能
let recipe = response.content
print(recipe.ingredients)  // [String]
print(recipe.steps)        // [String]
""")
            }
            .padding()
        }
    }

    private func generate() {
        isProcessing = true
        result = nil
        errorMessage = nil
        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "あなたはプロのシェフです。実用的で美味しいレシピを分かりやすく提案してください。"
                )
                let prompt = inputMode == .ingredients
                    ? "次の食材を使ったレシピを考えてください: \(input)"
                    : "「\(input)」のレシピを教えてください"
                let response = try await session.respond(to: prompt, generating: RecipeResult.self)
                result = response.content
            } catch { errorMessage = error.localizedDescription }
            isProcessing = false
        }
    }
}

private struct RecipeResultView: View {
    let result: RecipeResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // ヘッダー情報
            VStack(alignment: .leading, spacing: 6) {
                Text(result.dishName).font(.title2.bold())
                HStack(spacing: 16) {
                    Label(result.servings, systemImage: "person.2.fill")
                    Label(result.cookingTime, systemImage: "clock.fill")
                }
                .font(.subheadline).foregroundStyle(.secondary)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            // 材料
            listSection(title: "材料", icon: "cart.fill", color: .orange, items: result.ingredients)

            // 手順
            VStack(alignment: .leading, spacing: 10) {
                Label("手順", systemImage: "list.number").font(.headline)
                ForEach(Array(result.steps.enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(i + 1)")
                            .font(.caption.bold()).foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(Color.orange.gradient).clipShape(Circle())
                        Text(step).font(.subheadline)
                    }
                }
            }
            .padding()
            .background(Color(uiColor: UIColor.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            // ポイント
            if !result.tips.isEmpty {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "lightbulb.fill").foregroundStyle(.yellow)
                    Text(result.tips).font(.subheadline)
                }
                .padding()
                .background(Color.yellow.opacity(0.1))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }

    private func listSection(title: String, icon: String, color: Color, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: icon).font(.headline)
            ForEach(items, id: \.self) { item in
                HStack(spacing: 8) {
                    Circle().fill(color).frame(width: 6, height: 6)
                    Text(item).font(.subheadline)
                }
            }
        }
        .padding()
        .background(Color(uiColor: UIColor.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

// MARK: - Ideas Generation

private struct IdeasSectionView: View {
    @State private var topic = ""
    @State private var count = 5
    @State private var result: IdeasResult?
    @State private var isProcessing = false
    @State private var errorMessage: String?

    private let presets = ["新しいiOSアプリのアイデア", "チームの生産性向上策", "FoundationModelsの活用方法", "週末のアクティビティ"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeaderView(
                    icon: "lightbulb.fill",
                    color: .yellow,
                    title: "アイデア生成",
                    description: "テーマに沿ったアイデアを複数生成します",
                    apiNote: "@Generable IdeasResult + respond(to:generating:)"
                )

                // プリセット
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(presets, id: \.self) { preset in
                            Button(preset) { topic = preset }
                                .buttonStyle(.bordered).controlSize(.small).tint(.yellow)
                        }
                    }
                    .padding(.horizontal, 1)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Label("テーマ", systemImage: "text.cursor").font(.headline)
                    TextField("アイデアを出したいテーマを入力", text: $topic)
                        .padding(10)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                VStack(alignment: .leading, spacing: 8) {
                    Label("アイデア数: \(count)個", systemImage: "number").font(.headline)
                    Slider(value: Binding(get: { Double(count) }, set: { count = Int($0) }), in: 3...10, step: 1)
                        .tint(.yellow)
                }

                RunButton(title: "アイデアを生成", icon: "lightbulb.fill", isProcessing: isProcessing, color: .yellow, action: generate)
                    .disabled(topic.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let result { IdeasResultView(result: result) }
                if isProcessing { processingCard(text: "アイデアを生成中...") }
                if let error = errorMessage { ErrorBanner(message: error) }
            }
            .padding()
        }
    }

    private func generate() {
        isProcessing = true
        result = nil
        errorMessage = nil
        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "あなたは創造的なブレインストーミングの専門家です。多様で実用的なアイデアを提案してください。"
                )
                let prompt = "「\(topic)」について\(count)個のアイデアを提案してください。"
                let response = try await session.respond(to: prompt, generating: IdeasResult.self)
                result = response.content
            } catch { errorMessage = error.localizedDescription }
            isProcessing = false
        }
    }
}

private struct IdeasResultView: View {
    let result: IdeasResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // アイデアリスト
            VStack(alignment: .leading, spacing: 10) {
                Label("アイデア一覧", systemImage: "list.bullet").font(.headline)
                ForEach(Array(result.ideas.enumerated()), id: \.offset) { i, idea in
                    HStack(alignment: .top, spacing: 10) {
                        Text("\(i + 1)")
                            .font(.caption.bold()).foregroundStyle(.white)
                            .frame(width: 22, height: 22)
                            .background(Color.yellow.gradient).clipShape(Circle())
                        Text(idea).font(.subheadline)
                    }
                }
            }
            .padding()
            .background(Color(uiColor: UIColor.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))

            // おすすめ
            VStack(alignment: .leading, spacing: 6) {
                Label("最もおすすめ", systemImage: "star.fill").font(.headline).foregroundStyle(.yellow)
                Text(result.topRecommendation).font(.subheadline.bold())
                Text(result.reasoning).font(.caption).foregroundStyle(.secondary)
            }
            .padding()
            .background(Color.yellow.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

// MARK: - Code Generation

private struct CodeGenerationSectionView: View {
    @State private var description = ""
    @State private var language = ProgrammingLanguage.swift
    @State private var outputText = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?

    enum ProgrammingLanguage: String, CaseIterable, Identifiable {
        case swift      = "Swift"
        case python     = "Python"
        case javascript = "JavaScript"
        case kotlin     = "Kotlin"
        case typescript = "TypeScript"

        var id: String { rawValue }
        var icon: String {
            switch self {
            case .swift:      return "swift"
            case .python:     return "terminal.fill"
            case .javascript: return "globe"
            case .kotlin:     return "k.circle.fill"
            case .typescript: return "t.circle.fill"
            }
        }
    }

    private let presets = [
        "ファイルを読み込んで行ごとに処理する",
        "HTTPリクエストを送ってJSONをパースする",
        "配列を昇順にソートする関数",
        "UserDefaultsへの保存・読み込みHelper",
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeaderView(
                    icon: "chevron.left.forwardslash.chevron.right",
                    color: .green,
                    title: "コード生成",
                    description: "自然言語の説明からコードを生成します",
                    apiNote: "streamResponse(to:) + instructions"
                )

                // 言語選択
                VStack(alignment: .leading, spacing: 8) {
                    Label("言語", systemImage: "chevron.left.forwardslash.chevron.right").font(.headline)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(ProgrammingLanguage.allCases) { lang in
                                Button {
                                    language = lang
                                    outputText = ""
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: lang.icon).font(.caption)
                                        Text(lang.rawValue).font(.subheadline.weight(.medium))
                                    }
                                    .padding(.horizontal, 12).padding(.vertical, 7)
                                    .background(language == lang ? Color.green : Color(uiColor: UIColor.secondarySystemBackground))
                                    .foregroundStyle(language == lang ? .white : .primary)
                                    .clipShape(Capsule())
                                }
                            }
                        }
                        .padding(.horizontal, 1)
                    }
                }

                // プリセット
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(presets, id: \.self) { preset in
                            Button(preset) { description = preset }
                                .buttonStyle(.bordered).controlSize(.small).tint(.green)
                        }
                    }
                    .padding(.horizontal, 1)
                }

                // 説明入力
                VStack(alignment: .leading, spacing: 8) {
                    Label("やりたいこと", systemImage: "text.cursor").font(.headline)
                    TextEditor(text: $description)
                        .frame(minHeight: 100).padding(8)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                RunButton(title: "\(language.rawValue) コードを生成", icon: "sparkles", isProcessing: isProcessing, color: .green, action: generate)
                    .disabled(description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                // コード出力（等幅フォント）
                if !outputText.isEmpty || isProcessing {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Label("生成されたコード (\(language.rawValue))", systemImage: "doc.text")
                                .font(.headline).foregroundStyle(.green)
                            Spacer()
                            if isProcessing {
                                HStack(spacing: 6) {
                                    ProgressView().scaleEffect(0.75)
                                    Text("生成中...").font(.caption).foregroundStyle(.secondary)
                                }
                            } else if !outputText.isEmpty {
                                Button {
                                    UIPasteboard.general.string = outputText
                                } label: {
                                    Label("コピー", systemImage: "doc.on.doc").font(.caption)
                                }
                                .buttonStyle(.bordered).controlSize(.mini).tint(.green)
                            }
                        }
                        Divider()
                        ScrollView(.horizontal, showsIndicators: true) {
                            Text(outputText.isEmpty ? " " : outputText)
                                .font(.system(.caption, design: .monospaced))
                                .textSelection(.enabled)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                    }
                    .padding()
                    .background(Color(uiColor: UIColor.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .animation(.default, value: outputText)
                }

                if let error = errorMessage { ErrorBanner(message: error) }

                CodeSnippetView(code: """
// instructions で言語・スタイルを制御
let session = LanguageModelSession(
    instructions: \"\"\"
    You are an expert \\(language.rawValue) developer.
    Write clean, concise, well-commented code.
    \"\"\"
)

// ストリーミングでリアルタイム表示
for try await partial in session.streamResponse(to: prompt) {
    outputText = partial.content
}
""")
            }
            .padding()
        }
    }

    private func generate() {
        isProcessing = true
        outputText = ""
        errorMessage = nil
        Task {
            do {
                let session = LanguageModelSession(
                    instructions: "You are an expert \(language.rawValue) developer. Write clean, concise, and well-commented \(language.rawValue) code. Return only the code with brief comments, no extra explanation outside the code."
                )
                let prompt = "Write \(language.rawValue) code to: \(description)"
                for try await partial in session.streamResponse(to: prompt) {
                    outputText = partial.content
                }
            } catch { errorMessage = error.localizedDescription }
            isProcessing = false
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
