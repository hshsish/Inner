import SwiftUI

struct MoodSelector: View {
    @Binding var selection: MoodLevel?
    var compact = false
    var body: some View {
        HStack(spacing: 8) {
            ForEach(MoodLevel.allCases, id: \.self) { value in
                Button { withAnimation(.spring(response: 0.28, dampingFraction: 0.62)) { selection = value } } label: {
                    VStack(spacing: 5) {
                        Text(["😞", "🙁", "😐", "🙂", "😄"][value.rawValue - 1]).font(.system(size: compact ? 18 : 21))
                        Text("\(value.rawValue)").font(.system(size: 11, weight: .semibold))
                    }.frame(maxWidth: .infinity).frame(height: compact ? 46 : 58)
                }.buttonStyle(SelectionButtonStyle(isSelected: selection == value))
            }
        }
    }
}
