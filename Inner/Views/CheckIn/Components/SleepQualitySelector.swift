//
//  SleepQualitySelector.swift
//  Inner
//
//  Created by Karina Kazbekova on 01.10.2026.
//

import SwiftUI

struct SleepQualitySelector: View {
    @Binding var selection: SleepQuality?
    var compact = false
    @Environment(\.colorScheme) private var colorScheme
    private var labelColor: Color { colorScheme == .light ? Color(red: 0.25, green: 0.34, blue: 0.66) : .white }

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: compact ? 7 : 12
        ) {
            Text("Sleep quality")
                .font(compact ? .subheadline.weight(.semibold) : .headline)
                .foregroundStyle(labelColor)

            HStack(spacing: compact ? 5 : 8) {
                ForEach(SleepQuality.allCases, id: \.rawValue) { value in
                    Button {
                        selection = value
                    } label: {
                        Text(LocalizedStringKey(label(for: value)))
                            .font(.system(size: compact ? 10 : 13, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.68)
                            .allowsTightening(true)
                            .frame(maxWidth: .infinity, minHeight: compact ? 36 : 48)
                    }
                    .buttonStyle(
                        SelectionButtonStyle(
                            isSelected: selection == value
                        )
                    )
                }
            }
        }
    }

    private func label(
        for value: SleepQuality
    ) -> String {
        switch value {
        case .veryPoor:
            return "Very poor"
        case .poor:
            return "Poor"
        case .okay:
            return "Okay"
        case .good:
            return "Good"
        case .excellent:
            return "Excellent"
        }
    }
}

