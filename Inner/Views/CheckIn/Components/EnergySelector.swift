import SwiftUI

struct EnergySelector: View {
    @Binding var selection: EnergyLevel?
    var compact = false
    var body: some View {
        HStack(spacing: 8) {
            ForEach(EnergyLevel.allCases, id: \.self) { value in
                Button { withAnimation(.spring(response: 0.28, dampingFraction: 0.62)) { selection = value } } label: {
                    VStack(spacing: 5) {
                        Image(systemName: ["battery.0percent", "battery.25percent", "battery.50percent", "battery.75percent", "battery.100percent"][value.rawValue - 1]).font(.system(size: compact ? 16 : 19, weight: .medium))
                        Text("\(value.rawValue)").font(.system(size: 11, weight: .semibold))
                    }.frame(maxWidth: .infinity).frame(height: compact ? 46 : 58)
                }.buttonStyle(SelectionButtonStyle(isSelected: selection == value))
            }
        }
    }
}
