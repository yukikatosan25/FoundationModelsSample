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
            Tab("要約", systemImage: "doc.text.magnifyingglass") {
                SummaryView()
            }
            Tab("翻訳", systemImage: "globe") {
                TranslationView()
            }
            Tab("校正", systemImage: "checkmark.seal") {
                ProofreadingView()
            }
            Tab("文章生成", systemImage: "sparkles") {
                GenerationView()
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
