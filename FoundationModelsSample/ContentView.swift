// ContentView.swift
// FoundationModelsSample
//
// Created by 加藤雄輝 on 2026/04/01.

import SwiftUI
import UIKit
import FoundationModels

struct ContentView: View {
    var body: some View {
        if case .available = SystemLanguageModel.default.availability {
            MainTabView()
        } else {
            ModelUnavailableView()
        }
    }
}

// MARK: - Main Tab View

private struct MainTabView: View {
    var body: some View {
        TabView {
            Tab("テキスト処理", systemImage: "doc.text") {
                TextProcessingView()
            }
            Tab("分類", systemImage: "tag") {
                ClassificationView()
            }
            Tab("情報抽出", systemImage: "magnifyingglass.circle") {
                ExtractionView()
            }
            Tab("対話", systemImage: "bubble.left.and.bubble.right") {
                ConversationView()
            }
            Tab("コンテンツ", systemImage: "wand.and.stars") {
                ContentGenerationView()
            }
        }
    }
}

// MARK: - Model Unavailable View

private struct ModelUnavailableView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        ContentUnavailableView {
            Label("Apple Intelligence が必要です", systemImage: "brain.head.profile")
        } description: {
            Text("このアプリは Apple Intelligence 対応デバイスで動作します。\n設定 > Apple Intelligence & Siri から有効にしてください。")
        } actions: {
            Button("設定を開く") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            }
            .buttonStyle(.borderedProminent)
        }
    }
}

#Preview {
    ContentView()
}
