// TextProcessingView.swift
// テキスト処理タブ: 要約・翻訳・校正・文章生成をセグメントで切り替え

import SwiftUI

struct TextProcessingView: View {
    @State private var segment = Segment.summary

    enum Segment: String, CaseIterable {
        case summary      = "要約"
        case translation  = "翻訳"
        case proofreading = "校正"
        case generation   = "文章生成"
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("機能", selection: $segment) {
                    ForEach(Segment.allCases, id: \.self) {
                        Text($0.rawValue).tag($0)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.vertical, 8)

                Divider()

                switch segment {
                case .summary:      SummaryView()
                case .translation:  TranslationView()
                case .proofreading: ProofreadingView()
                case .generation:   GenerationView()
                }
            }
            .navigationTitle("テキスト処理")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}
