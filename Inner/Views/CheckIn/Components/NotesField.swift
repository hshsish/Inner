//
//  NotesField.swift
//  Inner
//
//  Created by Karina Kazbekova on 01.10.2026.
//

import SwiftUI

struct NotesField: View {
    @Binding var text: String
    var compact = false
    @Environment(\.colorScheme) private var colorScheme
    private var isLight: Bool { colorScheme == .light }
    private var labelColor: Color { isLight ? Color(red: 0.25, green: 0.34, blue: 0.66) : .white }

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: compact ? 5 : 12
        ) {
            Text("Anything else?")
                .font(compact ? .subheadline.weight(.semibold) : .headline)
                .foregroundStyle(labelColor)

            TextEditor(text: $text)
                .frame(minHeight: compact ? 42 : 120, maxHeight: compact ? 48 : 160)
                .padding(compact ? 5 : 10)
                .foregroundColor(labelColor)
                .tint(isLight ? Color(red: 0.35, green: 0.43, blue: 0.88) : .white)
                .scrollContentBackground(.hidden)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(isLight
                              ? Color(red: 0.94, green: 0.96, blue: 1.0)
                              : Color.white.opacity(0.07))
                )
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(isLight ? Color(red: 0.48, green: 0.55, blue: 0.88).opacity(0.22) : Color.white.opacity(0.10), lineWidth: 1))
        }
    }
}
