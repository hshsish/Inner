import SwiftUI

struct CheckInView: View {
    @Environment(\.locale) private var appLocale
    private let container: AppContainer
    private let period: CheckInPeriod
    private let onClose: () -> Void
    private let onComplete: () -> Void
    @Environment(\.colorScheme) private var colorScheme
    private var isLight: Bool { colorScheme == .light }
    private var mainText: Color { isLight ? Color(red: 0.25, green: 0.34, blue: 0.66) : .white }
    private var secondaryText: Color { isLight ? Color(red: 0.43, green: 0.53, blue: 0.76) : .white.opacity(0.68) }
    @State private var viewModel: CheckInViewModel
    @State private var appeared = false
    @State private var ambientPhase = false

    init(
        period: CheckInPeriod,
        container: AppContainer,
        onClose: @escaping () -> Void = {},
        onComplete: (() -> Void)? = nil
    ) {
        self.period = period
        self.container = container
        self.onClose = onClose
        self.onComplete = onComplete ?? onClose
        _viewModel = State(initialValue: CheckInViewModel(
            period: period,
            saveCheckIn: container.saveCheckIn,
            getCheckIn: container.getCheckIn,
            dateProvider: container.dateProvider
        ))
    }

    var body: some View {
        GeometryReader { geometry in
            let compact = geometry.size.height < 780
            ZStack {
                background
                VStack(alignment: .leading, spacing: 0) {
                    topBar
                    Spacer(minLength: compact ? 5 : 12)
                    introCompact(compact)
                    Spacer(minLength: compact ? 7 : 16)
                    selectorCard(title: "Mood", subtitle: "How are you feeling emotionally?", symbol: "face.smiling", tint: Color(red: 0.72, green: 0.62, blue: 1), compact: compact) {
                        MoodSelector(selection: $viewModel.mood, compact: compact)
                    }
                    Spacer(minLength: compact ? 5 : 10)
                    selectorCard(title: "Energy", subtitle: "How much energy do you have?", symbol: "bolt.fill", tint: Color(red: 0.42, green: 0.72, blue: 1), compact: compact) {
                        EnergySelector(selection: $viewModel.energy, compact: compact)
                    }
                    Spacer(minLength: compact ? 5 : 10)
                    selectorCard(title: "Stress", subtitle: "How tense or overwhelmed do you feel?", symbol: "waveform.path", tint: Color(red: 0.42, green: 0.82, blue: 0.75), compact: compact) {
                        StressSelector(selection: $viewModel.stress, compact: compact)
                    }
                    Spacer(minLength: compact ? 5 : 10)
                    if period == .morning {
                        glassCard(compact: compact) {
                            SleepQualitySelector(selection: $viewModel.sleepQuality, compact: compact)
                        }
                    } else {
                        glassCard(compact: compact) {
                            CheckInTagSelector(selection: $viewModel.tags, compact: compact)
                            NotesField(text: $viewModel.notes, compact: compact)
                        }
                    }
                    Spacer(minLength: compact ? 5 : 10)
                    if let errorMessage = viewModel.errorMessage {
                        Text(errorMessage).font(.footnote).foregroundStyle(.red)
                    }
                    saveButton(compact: compact)
                }
                .padding(.horizontal, 20)
                .padding(.top, compact ? 58 : 64)
                .padding(.bottom, 18)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
                closeButton
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .padding(.top, 54)
                    .padding(.trailing, 20)
            }
            .ignoresSafeArea()
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .ignoresSafeArea()
        .background((isLight ? Color(red: 0.95, green: 0.96, blue: 1.0) : Color(red: 0.035, green: 0.045, blue: 0.11)).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
        .task { await viewModel.load() }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.78)) { appeared = true }
            withAnimation(.easeInOut(duration: 5).repeatForever(autoreverses: true)) { ambientPhase = true }
        }
    }

    private var background: some View {
        Group {
            if isLight {
                ZStack {
                    LinearGradient(colors: [Color(red: 0.97, green: 0.97, blue: 1.0), Color(red: 0.91, green: 0.93, blue: 1.0), Color(red: 0.96, green: 0.97, blue: 1.0)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Circle().fill(Color(red: 0.58, green: 0.53, blue: 0.98).opacity(0.13)).frame(width: 280).blur(radius: 85).offset(x: ambientPhase ? 145 : 95, y: -230)
                    Circle().fill(Color(red: 0.40, green: 0.65, blue: 0.98).opacity(0.12)).frame(width: 240).blur(radius: 90).offset(x: -100, y: 220)
                }
            } else {
                ZStack {
                    LinearGradient(colors: [Color(red: 0.035, green: 0.045, blue: 0.12), Color(red: 0.075, green: 0.085, blue: 0.20), Color(red: 0.035, green: 0.055, blue: 0.14)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    Circle().fill(Color(red: 0.39, green: 0.34, blue: 0.95).opacity(0.27)).frame(width: 300).blur(radius: 85).offset(x: ambientPhase ? 145 : 95, y: -300)
                    Circle().fill(Color(red: 0.20, green: 0.56, blue: 0.98).opacity(0.18)).frame(width: 260).blur(radius: 90).offset(x: ambientPhase ? -150 : -90, y: 250)
                }
            }
        }
        .ignoresSafeArea()
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles").foregroundStyle(Color(red: 0.72, green: 0.66, blue: 1))
            Text("INNER").font(.system(size: 12, weight: .bold, design: .rounded)).tracking(3)
        }
        .foregroundStyle(mainText.opacity(0.82))
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var closeButton: some View {
        Button(action: onClose) {
            HStack(spacing: 6) {
                Text("Close")
                Image(systemName: "xmark").font(.system(size: 10, weight: .bold))
            }
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(isLight ? Color(red: 0.29, green: 0.25, blue: 0.78) : Color.white)
            .padding(.horizontal, 14).padding(.vertical, 10)
            .background {
                Capsule().fill(
                    isLight
                    ? LinearGradient(colors: [Color.white.opacity(0.98), Color(red: 0.88, green: 0.88, blue: 1.0)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    : LinearGradient(colors: [Color(red: 0.30, green: 0.27, blue: 0.72).opacity(0.72), Color(red: 0.10, green: 0.13, blue: 0.30).opacity(0.88)], startPoint: .topLeading, endPoint: .bottomTrailing)
                )
            }
            .overlay(Capsule().stroke(isLight ? Color(red: 0.38, green: 0.32, blue: 0.82).opacity(0.24) : Color.white.opacity(0.18), lineWidth: 1))
            .shadow(color: Color(red: 0.35, green: 0.30, blue: 0.82).opacity(isLight ? 0.12 : 0.10), radius: 12, y: 5)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Close check-in"))
    }

    private func introCompact(_ compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: compact ? 4 : 10) {
            Text(timeGreeting)
                .font(.system(size: compact ? 29 : 35, weight: .bold, design: .rounded))
                .tracking(-0.8)
                .foregroundStyle(mainText)
                .contentTransition(.opacity)
            Text("Take a moment to check in with yourself.")
                .font(.system(size: compact ? 13 : 16, weight: .regular))
                .foregroundStyle(secondaryText)
            Text(Date.now.formatted(.dateTime.locale(appLocale).weekday(.wide).month(.wide).day()).uppercased())
                .font(.system(size: compact ? 9 : 10, weight: .semibold)).tracking(1.8)
                .foregroundStyle(Color(red: 0.72, green: 0.68, blue: 1).opacity(0.9))
                .padding(.top, 2)
        }
        .opacity(appeared ? 1 : 0).offset(y: appeared ? 0 : 12)
        .animation(.easeOut(duration: 0.5), value: appeared)
    }

    private var timeGreeting: LocalizedStringKey {
        let hour = Calendar.current.component(.hour, from: .now)
        switch hour {
        case 4..<12: return "Good morning"
        case 12..<17: return "Good afternoon"
        case 17..<22: return "Good evening"
        default: return "Good night"
        }
    }

    private var purposeCard: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "heart.text.clipboard.fill")
                .font(.system(size: 18)).foregroundStyle(Color(red: 0.78, green: 0.72, blue: 1))
                .frame(width: 40, height: 40)
                .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 13))
            VStack(alignment: .leading, spacing: 4) {
                Text("Why this matters").font(.system(size: 14, weight: .semibold)).foregroundStyle(mainText)
                Text("A few quick answers help INNER connect your feelings with sleep, recovery and activity — so insights become personal to you.")
                    .font(.system(size: 12)).lineSpacing(3).foregroundStyle(secondaryText)
            }
        }
        .padding(15)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(.white.opacity(0.14), lineWidth: 1))
    }

    private func selectorCard<Content: View>(title: LocalizedStringKey, subtitle: LocalizedStringKey, symbol: String, tint: Color, compact: Bool, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: compact ? 6 : 12) {
            HStack(spacing: 9) {
                Image(systemName: symbol)
                    .font(.system(size: compact ? 13 : 15, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: compact ? 29 : 34, height: compact ? 29 : 34)
                    .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title).font(.system(size: compact ? 15 : 17, weight: .semibold)).foregroundStyle(mainText)
                    Text(subtitle).font(.system(size: compact ? 9 : 11)).foregroundStyle(secondaryText).lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            content()
        }
        .padding(compact ? 10 : 16)
        .background {
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isLight
                          ? LinearGradient(colors: [.white.opacity(0.96), tint.opacity(0.07)], startPoint: .topLeading, endPoint: .bottomTrailing)
                          : LinearGradient(colors: [tint.opacity(0.19), Color(red: 0.22, green: 0.25, blue: 0.48).opacity(0.25), Color(red: 0.10, green: 0.13, blue: 0.30).opacity(0.52)], startPoint: .topLeading, endPoint: .bottomTrailing))
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isLight ? .white.opacity(0.20) : .white.opacity(0.035))
                Circle().fill(tint.opacity(0.13)).frame(width: 120, height: 80).blur(radius: 35).offset(x: 18, y: -35)
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).stroke(isLight ? tint.opacity(0.16) : .white.opacity(0.16), lineWidth: 1))
        .shadow(color: tint.opacity(0.08), radius: 18, y: 8)
    }

    private func glassCard<Content: View>(compact: Bool = false, @ViewBuilder content: () -> Content) -> some View {
        content()
            .padding(compact ? 10 : 16)
            .background {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .fill(isLight
                          ? LinearGradient(colors: [.white.opacity(0.96), Color(red: 0.94, green: 0.95, blue: 1.0)], startPoint: .topLeading, endPoint: .bottomTrailing)
                          : LinearGradient(colors: [Color(red: 0.25, green: 0.27, blue: 0.52).opacity(0.42), Color(red: 0.10, green: 0.13, blue: 0.31).opacity(0.62)], startPoint: .topLeading, endPoint: .bottomTrailing))
            }
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).stroke(isLight ? InnerStyle.blue.opacity(0.16) : .white.opacity(0.15), lineWidth: 1))
            .shadow(color: Color(red: 0.36, green: 0.46, blue: 0.82).opacity(0.12), radius: 20, y: 10)
    }

    private func saveButton(compact: Bool) -> some View {
        Button {
            Task { if await viewModel.save() { onComplete() } }
        } label: {
            HStack(spacing: 9) {
                if viewModel.isSaving { ProgressView().tint(.white) }
                else { Text("Save check-in"); Image(systemName: "arrow.right") }
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity).padding(.vertical, compact ? 12 : 17)
            .background(LinearGradient(colors: [Color(red: 0.48, green: 0.42, blue: 0.98), Color(red: 0.27, green: 0.52, blue: 0.96)], startPoint: .leading, endPoint: .trailing), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.24), lineWidth: 1))
            .shadow(color: Color(red: 0.38, green: 0.40, blue: 0.98).opacity(0.32), radius: 18, y: 8)
        }
        .buttonStyle(.plain)
        .disabled(!viewModel.canSave || viewModel.isSaving)
        .opacity(viewModel.canSave ? 1 : 0.55)
    }
}
