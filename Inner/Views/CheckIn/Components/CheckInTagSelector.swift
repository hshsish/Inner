//
//  CheckInTagSelector.swift
//  Inner
//
//  Created by Karina Kazbekova on 01.10.2026.
//

import SwiftUI

struct CheckInTagSelector: View {
    @Binding var selection: [CheckInTag]
    var compact = false
    @Environment(\.colorScheme) private var colorScheme
    private var labelColor: Color { colorScheme == .light ? Color(red: 0.25, green: 0.34, blue: 0.66) : .white }

    private let tags = Array(CheckInTag.allCases)

    var body: some View {
        VStack(
            alignment: .leading,
            spacing: compact ? 6 : 12
        ) {
            Text("What shaped your day?")
                .font(compact ? .subheadline.weight(.semibold) : .headline)
                .foregroundStyle(labelColor)

            LazyVGrid(
                columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ],
                spacing: compact ? 5 : 10
            ) {
                ForEach(tags, id: \.rawValue) { tag in
                    Button {
                        toggle(tag)
                    } label: {
                        Text(LocalizedStringKey(title(for: tag)))
                            .font(.system(size: compact ? 11 : 13, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, minHeight: compact ? 32 : 46)
                    }
                    .buttonStyle(
                        SelectionButtonStyle(
                            isSelected: selection.contains(tag)
                        )
                    )
                }
            }
        }
    }

    private func toggle(
        _ tag: CheckInTag
    ) {
        if selection.contains(tag) {
            selection.removeAll {
                $0 == tag
            }
        } else {
            selection.append(tag)
        }
    }

    private func title(
        for tag: CheckInTag
    ) -> String {
        switch tag {
        case .work:
            return "Work"
        case .exercise:
            return "Exercise"
        case .social:
            return "Social"
        case .relax:
            return "Relax"
        case .poorSleep:
            return "Poor sleep"
        case .caffeine:
            return "Caffeine"
        case .outdoors:
            return "Outdoors"
        case .mindfulness:
            return "Mindfulness"
        case .alcohol:
            return "Alcohol"
        case .illness:
            return "Unwell"
        case .screenTime:
            return "Screen time"
        case .other:
            return "Other"
        case .water:
            return "Water"
        case .daylight:
            return "Daylight"
        case .smoking:
            return "Smoking"
        }
    }
}

