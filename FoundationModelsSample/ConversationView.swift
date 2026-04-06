// ConversationView.swift
// 機能: 対話（チャットボット / Q&A）
// API: LanguageModelSession を保持して多ターン会話

import SwiftUI
import UIKit
import FoundationModels

// MARK: - Chat Message Model

struct ChatMessage: Identifiable {
    let id = UUID()
    let role: Role
    let content: String

    enum Role {
        case user
        case assistant
    }
}

// MARK: - Top-level View

struct ConversationView: View {
    @State private var segment = Segment.chat

    enum Segment: String, CaseIterable {
        case chat = "チャット"
        case qa   = "Q&A"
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
                case .chat: ChatSectionView()
                case .qa:   QASectionView()
                }
            }
            .navigationTitle("対話")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - Chat Section

private struct ChatSectionView: View {
    // セッションを保持して多ターン会話を実現
    @State private var session = LanguageModelSession(
        instructions: "あなたは親切で知識豊富なアシスタントです。日本語で自然に会話してください。"
    )
    @State private var messages: [ChatMessage] = []
    @State private var inputText = ""
    @State private var streamingText = ""
    @State private var isStreaming = false
    @State private var errorMessage: String?
    @State private var showCodeSnippet = false

    var body: some View {
        VStack(spacing: 0) {
            // ヘッダー
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Label("多ターン会話", systemImage: "bubble.left.and.bubble.right.fill")
                        .font(.caption.bold()).foregroundStyle(.cyan)
                    Text("セッションを保持して文脈のある会話を継続")
                        .font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    messages = []
                    streamingText = ""
                    errorMessage = nil
                    session = LanguageModelSession(
                        instructions: "あなたは親切で知識豊富なアシスタントです。日本語で自然に会話してください。"
                    )
                } label: {
                    Label("リセット", systemImage: "arrow.counterclockwise")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .controlSize(.mini)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)

            // メッセージエリア
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 12) {
                        if messages.isEmpty && !isStreaming {
                            emptyChatPlaceholder
                        }
                        ForEach(messages) { message in
                            ChatBubble(message: message)
                        }
                        if isStreaming {
                            ChatBubble(
                                message: ChatMessage(role: .assistant, content: streamingText.isEmpty ? "..." : streamingText),
                                isAnimating: true
                            )
                        }
                        if let error = errorMessage {
                            ErrorBanner(message: error).padding(.horizontal)
                        }
                        Color.clear.frame(height: 1).id("bottom")
                    }
                    .padding()
                }
                .onChange(of: messages.count) { proxy.scrollTo("bottom") }
                .onChange(of: streamingText) { proxy.scrollTo("bottom") }
            }

            Divider()

            // 入力エリア
            HStack(spacing: 10) {
                TextField("メッセージを入力...", text: $inputText, axis: .vertical)
                    .lineLimit(1...4)
                    .textFieldStyle(.plain)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(Color(uiColor: UIColor.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                Button(action: sendMessage) {
                    Image(systemName: isStreaming ? "stop.circle.fill" : "arrow.up.circle.fill")
                        .font(.title2)
                        .foregroundStyle(canSend ? .cyan : .secondary)
                }
                .disabled(!canSend && !isStreaming)
            }
            .padding()
        }
        .background(Color(uiColor: UIColor.systemBackground))
    }

    private var canSend: Bool {
        !inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !isStreaming
    }

    private var emptyChatPlaceholder: some View {
        VStack(spacing: 16) {
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 48)).foregroundStyle(.tertiary)
            Text("会話を始めましょう")
                .font(.headline).foregroundStyle(.secondary)
            Text("FoundationModels の LanguageModelSession は\nセッションを保持して文脈を記憶します")
                .font(.caption).foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)

            // サンプルプロンプト
            VStack(spacing: 8) {
                ForEach(["FoundationModelsについて教えて", "iOSアプリ開発の魅力は？", "Swiftの特徴を3つ挙げて"], id: \.self) { prompt in
                    Button(prompt) { inputText = prompt }
                        .font(.caption)
                        .padding(.horizontal, 12).padding(.vertical, 6)
                        .background(Color.cyan.opacity(0.1))
                        .foregroundStyle(.cyan)
                        .clipShape(Capsule())
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 40)
    }

    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        messages.append(ChatMessage(role: .user, content: text))
        inputText = ""
        isStreaming = true
        streamingText = ""
        errorMessage = nil

        Task {
            do {
                // 同じ session を再利用 → 会話履歴が自動的に維持される
                for try await partial in session.streamResponse(to: text) {
                    streamingText = partial.content
                }
                messages.append(ChatMessage(role: .assistant, content: streamingText))
            } catch {
                errorMessage = error.localizedDescription
            }
            streamingText = ""
            isStreaming = false
        }
    }
}

// MARK: - Chat Bubble

private struct ChatBubble: View {
    let message: ChatMessage
    var isAnimating: Bool = false

    var isUser: Bool { message.role == .user }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            if isUser { Spacer(minLength: 60) }

            if !isUser {
                Image(systemName: "brain.head.profile")
                    .font(.caption).foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(Color.cyan.gradient).clipShape(Circle())
            }

            Text(message.content)
                .font(.body)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(isUser ? Color.cyan : Color(uiColor: UIColor.secondarySystemBackground))
                .foregroundStyle(isUser ? .white : .primary)
                .clipShape(
                    RoundedRectangle(cornerRadius: 18)
                )
                .overlay(
                    isAnimating ? RoundedRectangle(cornerRadius: 18)
                        .strokeBorder(Color.cyan.opacity(0.5), lineWidth: 1) : nil
                )
                .textSelection(.enabled)

            if !isUser { Spacer(minLength: 60) }
        }
    }
}

// MARK: - Q&A Section

private struct QASectionView: View {
    @State private var context = ""
    @State private var question = ""
    @State private var answer = ""
    @State private var isProcessing = false
    @State private var errorMessage: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                FeatureHeaderView(
                    icon: "questionmark.bubble.fill",
                    color: .mint,
                    title: "Q&A",
                    description: "コンテキストをもとに質問に回答します",
                    apiNote: "instructions + streamResponse(to:)"
                )

                // コンテキスト
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Label("コンテキスト（参照情報）", systemImage: "doc.text").font(.headline)
                        Spacer()
                        Button("サンプル") { context = sampleContext }
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    TextEditor(text: $context)
                        .frame(minHeight: 100).padding(8)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    Text("参照させたい文書・情報をここに貼り付けてください")
                        .font(.caption).foregroundStyle(.tertiary)
                }

                // 質問
                VStack(alignment: .leading, spacing: 8) {
                    Label("質問", systemImage: "questionmark.circle").font(.headline)
                    TextField("例: FoundationModels の対応デバイスは？", text: $question)
                        .padding(10)
                        .background(Color(uiColor: UIColor.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                }

                RunButton(title: "回答を生成する", icon: "questionmark.bubble.fill", isProcessing: isProcessing, color: .mint, action: askQuestion)
                    .disabled(question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                OutputCard(title: "回答", content: answer, isStreaming: isProcessing, accentColor: .mint)

                if let error = errorMessage { ErrorBanner(message: error) }

                CodeSnippetView(code: """
// コンテキストを instructions に組み込む
let session = LanguageModelSession(
    instructions: \"\"\"
    以下のコンテキストをもとに質問に回答してください。
    コンテキスト: \\(context)
    \"\"\"
)

for try await partial in session.streamResponse(to: question) {
    answer = partial.content
}
""")
            }
            .padding()
        }
    }

    private func askQuestion() {
        isProcessing = true
        answer = ""
        errorMessage = nil
        Task {
            do {
                let instructions = context.isEmpty
                    ? "あなたは知識豊富なアシスタントです。質問に正確に回答してください。"
                    : "あなたは知識豊富なアシスタントです。以下のコンテキストをもとに質問に回答してください。コンテキスト以外の情報が必要な場合はその旨を伝えてください。\n\nコンテキスト:\n\(context)"
                let session = LanguageModelSession(instructions: instructions)
                for try await partial in session.streamResponse(to: question) {
                    answer = partial.content
                }
            } catch { errorMessage = error.localizedDescription }
            isProcessing = false
        }
    }
}

private let sampleContext = """
FoundationModels は Apple が WWDC 2025 で発表したフレームワークです。
iOS 26 以降で使用でき、オンデバイスで動作します。
対応デバイス: iPhone 15 Pro 以降、M1 以降の iPad / Mac。
主な機能: テキスト生成、要約、翻訳、構造化出力（@Generable）、ツール呼び出し。
ネットワーク接続不要でプライバシーが保護されます。
"""
