import SwiftUI

struct StressSelector: View {
    @Binding var selection: StressLevel?
    var compact = false
    var body: some View {
        HStack(spacing: 8) {
            ForEach(StressLevel.allCases, id: \.self) { value in
                Button { withAnimation(.spring(response: 0.28, dampingFraction: 0.62)) { selection = value } } label: {
                    VStack(spacing: 5) {
                        Image(systemName: ["1.circle", "2.circle", "3.circle", "4.circle", "5.circle"][value.rawValue - 1]).font(.system(size: compact ? 16 : 19, weight: .medium))
                        Text("\(value.rawValue)").font(.system(size: 11, weight: .semibold))
                    }.frame(maxWidth: .infinity).frame(height: compact ? 46 : 58)
                }.buttonStyle(SelectionButtonStyle(isSelected: selection == value))
            }
        }
    }
}
