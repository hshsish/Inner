import SwiftUI

struct WelcomeView: View {
    let onGetStarted: () -> Void

    @AppStorage("inner.language") private var language = "system"
    @State private var page = 0
    @State private var selectedState = 1
    @State private var waveMotion = true
    @State private var revealPageContent = false
    @State private var sleepCardFloat = false
    @State private var heroCardFloat = false

    private let pageCount = 5
    private let accent = Color(red: 0.486, green: 0.525, blue: 1.0)
    private let lavender = Color(red: 0.647, green: 0.706, blue: 0.988)
    private let muted = Color(red: 0.58, green: 0.61, blue: 0.73)

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                topBar

                TabView(selection: $page) {
                    heroPage.tag(0)
                    healthSignalsPage.tag(1)
                    personalBaselinePage.tag(2)
                    privacyPage.tag(3)
                    todayPreviewPage.tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.48, dampingFraction: 0.88), value: page)

                footer
            }
            .padding(.top, 8)
            .padding(.bottom, 12)
        }
        .preferredColorScheme(.dark)
        .onAppear { triggerPageEntrance() }
        .onChange(of: page) { _ in triggerPageEntrance() }
    }

    private func triggerPageEntrance() {
        revealPageContent = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            withAnimation(.spring(response: 0.62, dampingFraction: 0.82)) {
                revealPageContent = true
            }
        }
    }

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.045, green: 0.052, blue: 0.105), Color(red: 0.105, green: 0.115, blue: 0.22), Color(red: 0.045, green: 0.052, blue: 0.105)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            RadialGradient(colors: [accent.opacity(0.25), .clear], center: .top, startRadius: 10, endRadius: 470)
            RadialGradient(colors: [Color(red: 0.30, green: 0.34, blue: 0.78).opacity(0.12), .clear], center: .bottomTrailing, startRadius: 5, endRadius: 340)
        }
        .ignoresSafeArea()
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 5) {
                ForEach(0..<4, id: \.self) { index in
                    Capsule()
                        .fill(index == min(page, 3) ? lavender : Color.white.opacity(0.18))
                        .frame(width: index == min(page, 3) ? 25 : 7, height: 6)
                        .animation(.spring(response: 0.35, dampingFraction: 0.78), value: page)
                }
            }

            Spacer()

            HStack(spacing: 2) {
                languageButton("RU", value: "ru")
                languageButton("EN", value: "en")
                languageButton("ES", value: "es")
            }
            .padding(3)
            .background(.white.opacity(0.055), in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.10), lineWidth: 1))
        }
        .padding(.horizontal, 25)
        .padding(.bottom, 8)
    }

    private func languageButton(_ title: String, value: String) -> some View {
        Button {
            language = value
        } label: {
            Text(title)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(language == value ? .white : muted)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .background {
                    if language == value {
                        Capsule().fill(accent.opacity(0.42))
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    private var footer: some View {
        Group {
            if page == 1 {
                HStack(spacing: 10) {
                    Button {
                        withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) { page = 0 }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.88))
                            .frame(width: 52, height: 54)
                            .background(glass(cornerRadius: 19))
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) { page = 2 }
                    } label: {
                        HStack(spacing: 9) {
                            Text(LocalizedStringKey("Welcome.Continue"))
                            Image(systemName: "arrow.right").font(.system(size: 14, weight: .bold))
                        }
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(LinearGradient(colors: [accent, Color(red: 0.61, green: 0.64, blue: 1)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 21, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 21, style: .continuous).stroke(.white.opacity(0.22), lineWidth: 1))
                        .shadow(color: accent.opacity(0.32), radius: 20, x: 0, y: 9)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 25)
                .padding(.top, 8)
            } else {
                VStack(spacing: 10) {
                    Button {
                        if page < pageCount - 1 {
                            withAnimation(.spring(response: 0.48, dampingFraction: 0.86)) { page += 1 }
                        } else {
                            onGetStarted()
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Text(LocalizedStringKey(page == pageCount - 1 ? "Welcome.ConnectHealth" : "Welcome.Continue"))
                            Spacer()
                            Image(systemName: page == pageCount - 1 ? "heart.fill" : "arrow.right")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 21)
                        .frame(height: 58)
                        .background(LinearGradient(colors: [accent, Color(red: 0.61, green: 0.64, blue: 1)], startPoint: .leading, endPoint: .trailing), in: RoundedRectangle(cornerRadius: 21, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 21, style: .continuous).stroke(.white.opacity(0.22), lineWidth: 1))
                        .shadow(color: accent.opacity(0.32), radius: 20, x: 0, y: 9)
                    }
                    .buttonStyle(.plain)

                    if page == 0 {
                        Button {
                            withAnimation(.spring(response: 0.48, dampingFraction: 0.88)) { page = pageCount - 1 }
                        } label: {
                            Text(LocalizedStringKey("Welcome.AlreadyHaveHealth"))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(muted)
                        }
                        .buttonStyle(.plain)
                    } else {
                        Button {
                            withAnimation(.spring(response: 0.48, dampingFraction: 0.88)) { page = max(0, page - 1) }
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: "chevron.left").font(.system(size: 10, weight: .bold))
                                Text(LocalizedStringKey("Welcome.Back"))
                            }
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(muted)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 25)
                .padding(.top, 8)
            }
        }
        .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.58))
    }

    // MARK: - 1. Brand / biometric introduction
    private var heroPage: some View {
        GeometryReader { proxy in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    VStack(spacing: 13) {
                        HStack(spacing: 7) {
                            Circle().fill(lavender).frame(width: 6, height: 6).shadow(color: lavender, radius: 6)
                            Text(LocalizedStringKey("Welcome.StatusBalanced"))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white.opacity(0.92))
                        }
                        .padding(.horizontal, 13).padding(.vertical, 8)
                        .background(glass(cornerRadius: 15))
                        .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.05))

                        BiometricWave(accent: lavender, secondary: accent, isAnimating: waveMotion)
                            .frame(height: min(145, proxy.size.height * 0.22))
                            .overlay(alignment: .topLeading) {
                                Text("HRV  •  LIVE RHYTHM")
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                    .tracking(1.4)
                                    .foregroundStyle(muted.opacity(0.9))
                                    .padding(13)
                            }
                            .overlay(alignment: .bottomTrailing) {
                                Text("42.6 ms")
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(lavender)
                                    .padding(12)
                            }
                            .background(Color(red: 0.035, green: 0.045, blue: 0.095).opacity(0.72), in: RoundedRectangle(cornerRadius: 25, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 25, style: .continuous).stroke(.white.opacity(0.09), lineWidth: 1))
                            .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.13))

                        balanceCard
                            .offset(y: heroCardFloat ? -3 : 3)
                            .animation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true), value: heroCardFloat)
                            .onAppear { heroCardFloat = true }
                            .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.21))
                    }
                    .padding(.top, 12)

                    VStack(spacing: 11) {
                        Text("INNER")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .tracking(4)
                            .foregroundStyle(lavender)
                            .padding(.horizontal, 13).padding(.vertical, 6)
                            .background(accent.opacity(0.13), in: Capsule())
                            .overlay(Capsule().stroke(lavender.opacity(0.2), lineWidth: 1))

                        Text(LocalizedStringKey("Welcome.HeroTitle"))
                            .font(.system(size: 31, weight: .bold, design: .rounded))
                            .tracking(-0.7)
                            .lineSpacing(1)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(LocalizedStringKey("Welcome.HeroSubtitle"))
                            .font(.system(size: 13, weight: .regular))
                            .lineSpacing(4)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(muted)
                            .frame(maxWidth: 315)
                    }
                    .padding(.top, 22)
                    .padding(.bottom, 18)
                    .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.31))
                }
                .frame(minHeight: proxy.size.height, alignment: .center)
                .padding(.horizontal, 25)
            }
        }
    }

    private var balanceCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Label(LocalizedStringKey("Welcome.BalanceIndex"), systemImage: "sparkles")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.92))
                Spacer()
                HStack(spacing: 4) {
                    Text("44%")
                    Text(LocalizedStringKey("Welcome.Optimal"))
                }
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(lavender)
            }
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.08))
                    Capsule().fill(accent.opacity(0.32)).frame(width: geometry.size.width * 0.54).offset(x: geometry.size.width * 0.22)
                    RoundedRectangle(cornerRadius: 2).fill(lavender).frame(width: 10, height: 10).rotationEffect(.degrees(45)).offset(x: geometry.size.width * 0.44 - 5)
                }
            }
            .frame(height: 10)
            HStack {
                metricMini(title: "Welcome.Sleep", value: "8h 23m", detail: "· 99")
                Rectangle().fill(.white.opacity(0.10)).frame(width: 1, height: 24)
                metricMini(title: "Welcome.HeartRate", value: "73", detail: " bpm")
            }
        }
        .padding(16)
        .background(glass(cornerRadius: 23))
    }

    private func metricMini(title: String, value: String, detail: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(LocalizedStringKey(title)).font(.system(size: 10)).foregroundStyle(muted)
            HStack(spacing: 2) {
                Text(value).foregroundStyle(.white)
                Text(detail).foregroundStyle(lavender)
            }
            .font(.system(size: 12, weight: .bold, design: .monospaced))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 2. Health signals — layout matched to the supplied HTML mockup
    private var healthSignalsPage: some View {
        GeometryReader { proxy in
            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 7) {
                    Text(LocalizedStringKey("Welcome.SignalsEyebrow"))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .tracking(1.9)
                        .foregroundStyle(lavender)
                        .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.05))

                    Text(LocalizedStringKey("Welcome.SignalsTitle"))
                        .font(.system(size: 27, weight: .heavy, design: .rounded))
                        .tracking(-0.55)
                        .lineSpacing(1)
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.13))

                    Text(LocalizedStringKey("Welcome.SignalsSubtitle"))
                        .font(.system(size: 13.2, weight: .regular))
                        .lineSpacing(3.2)
                        .foregroundStyle(muted)
                        .fixedSize(horizontal: false, vertical: true)
                        .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.21))
                }
                .padding(.top, 15)

                Spacer(minLength: 13)

                VStack(spacing: 10) {
                    // Sleep card: icon, score, duration and segmented stages all on one glass surface.
                    HStack(spacing: 0) {
                        HStack(spacing: 11) {
                            iconTile("moon.stars.fill", tint: lavender, size: 42)
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(spacing: 7) {
                                    Text(LocalizedStringKey("Welcome.Sleep"))
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(.white)
                                    Text("Score 99")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color(red: 0.77, green: 0.80, blue: 1))
                                        .padding(.horizontal, 8).padding(.vertical, 4)
                                        .background(accent.opacity(0.25), in: Capsule())
                                }
                                Text(LocalizedStringKey("Welcome.SleepSubtitle"))
                                    .font(.system(size: 10.5))
                                    .foregroundStyle(muted)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.82)
                            }
                        }
                        Spacer(minLength: 5)
                        Text("8h 23m")
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }

                    GeometryReader { geometry in
                        let availableWidth = geometry.size.width - 9
                        HStack(spacing: 3) {
                            RoundedRectangle(cornerRadius: 3).fill(Color(red: 0.36, green: 0.40, blue: 0.91)).frame(width: availableWidth * 0.14)
                            RoundedRectangle(cornerRadius: 3).fill(accent).frame(width: availableWidth * 0.54)
                            RoundedRectangle(cornerRadius: 3).fill(Color(red: 0.71, green: 0.74, blue: 1)).frame(width: availableWidth * 0.26)
                            RoundedRectangle(cornerRadius: 3).fill(Color(red: 0.37, green: 0.41, blue: 0.59)).frame(width: availableWidth * 0.06)
                        }
                    }
                    .frame(height: 6)
                    .clipShape(Capsule())
                    .background(.white.opacity(0.055), in: Capsule())
                }
                .padding(16)
                .background(glass(cornerRadius: 24))
                .offset(y: sleepCardFloat ? -2.5 : 2.5)
                .animation(.easeInOut(duration: 3.0).repeatForever(autoreverses: true), value: sleepCardFloat)
                .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.29))
                .onAppear { sleepCardFloat = true }

                HStack(spacing: 10) {
                    signalCard(icon: "heart.fill", title: "Welcome.RestingHeartRate", value: "73", unit: "bpm", points: [0.48, 0.58, 0.42, 0.65, 0.53, 0.61, 0.47], lineColor: Color(red: 0.61, green: 0.64, blue: 1))
                    signalCard(icon: "waveform.path", title: "Welcome.HRV", value: "42.6", unit: "ms", points: [0.56, 0.42, 0.72, 0.55, 0.82, 0.65, 0.76], lineColor: accent)
                }
                .padding(.top, 10)
                .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.39))

                HStack(spacing: 11) {
                    iconTile("applewatch", tint: lavender, size: 34)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(LocalizedStringKey("Welcome.AppleWatch"))
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(.white)
                        Text(LocalizedStringKey("Welcome.AppleWatchSubtitle"))
                            .font(.system(size: 10.5))
                            .foregroundStyle(muted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    Spacer(minLength: 4)
                    Text("watchOS")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(lavender)
                        .padding(.horizontal, 9).padding(.vertical, 5)
                        .background(accent.opacity(0.20), in: Capsule())
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 12)
                .background(glass(cornerRadius: 20))
                .padding(.top, 10)
                .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.49))

                Spacer(minLength: 12)
            }
            .padding(.horizontal, 25)
            .padding(.bottom, 8)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func signalCard(icon: String, title: String, value: String, unit: String, points: [CGFloat], lineColor: Color) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 3) {
                Text(LocalizedStringKey(title))
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 0)
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(lavender)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 23, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text(unit).font(.system(size: 10)).foregroundStyle(muted)
            }
            AnimatedSparkline(points: points, color: lineColor, isVisible: revealPageContent)
                .frame(height: 17)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(glass(cornerRadius: 22))
    }

    // MARK: - 3. Personal baseline / interactive check-in
    private var personalBaselinePage: some View {
        pageScroll {
            pageHeading(eyebrow: "Welcome.BaselineEyebrow", title: "Welcome.BaselineTitle", subtitle: "Welcome.BaselineSubtitle")

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(LocalizedStringKey("Welcome.CurrentBalance")).font(.system(size: 11, weight: .medium)).foregroundStyle(muted)
                        Text(LocalizedStringKey(["Welcome.Calm", "Welcome.Balanced", "Welcome.Focus"][selectedState]))
                            .font(.system(size: 21, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    Text(["32%", "44%", "68%"][selectedState])
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundStyle(lavender)
                }
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.07))
                        Capsule().fill(LinearGradient(colors: [accent.opacity(0.4), lavender], startPoint: .leading, endPoint: .trailing)).frame(width: geometry.size.width * CGFloat([0.32, 0.44, 0.68][selectedState]))
                        Circle().fill(.white).frame(width: 13, height: 13).shadow(color: lavender.opacity(0.7), radius: 7).offset(x: geometry.size.width * CGFloat([0.32, 0.44, 0.68][selectedState]) - 6)
                    }
                }
                .frame(height: 13)

                HStack(spacing: 7) {
                    stateButton(title: "Welcome.Calm", icon: "leaf", index: 0)
                    stateButton(title: "Welcome.Balanced", icon: "sparkles", index: 1)
                    stateButton(title: "Welcome.Focus", icon: "scope", index: 2)
                }

                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "info.circle.fill").foregroundStyle(lavender).font(.system(size: 15))
                    Text(LocalizedStringKey("Welcome.BaselineInsight"))
                        .font(.system(size: 11)).foregroundStyle(muted).lineSpacing(3)
                }
                .padding(13)
                .background(.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(17)
            .background(glass(cornerRadius: 24))
        }
    }

    private func stateButton(title: String, icon: String, index: Int) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.72)) { selectedState = index }
        } label: {
            VStack(spacing: 7) {
                Image(systemName: icon).font(.system(size: 14, weight: .semibold))
                Text(LocalizedStringKey(title)).font(.system(size: 9, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
            }
            .foregroundStyle(selectedState == index ? .white : muted)
            .frame(maxWidth: .infinity).frame(height: 66)
            .background(selectedState == index ? accent.opacity(0.28) : .white.opacity(0.035), in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 15, style: .continuous).stroke(selectedState == index ? lavender.opacity(0.35) : .white.opacity(0.07), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: - 4. HealthKit and privacy
    private var privacyPage: some View {
        pageScroll {
            pageHeading(eyebrow: "Welcome.PrivacyEyebrow", title: "Welcome.PrivacyTitle", subtitle: "Welcome.PrivacySubtitle")

            VStack(spacing: 0) {
                permissionRow(icon: "bed.double.fill", title: "Welcome.PermissionSleep", subtitle: "Welcome.PermissionSleepSubtitle")
                Divider().overlay(.white.opacity(0.07)).padding(.leading, 59)
                permissionRow(icon: "waveform.path.ecg", title: "Welcome.PermissionHeart", subtitle: "Welcome.PermissionHeartSubtitle")
                Divider().overlay(.white.opacity(0.07)).padding(.leading, 59)
                permissionRow(icon: "figure.walk", title: "Welcome.PermissionActivity", subtitle: "Welcome.PermissionActivitySubtitle")
            }
            .padding(.horizontal, 14)
            .background(glass(cornerRadius: 23))

            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "lock.shield.fill").font(.system(size: 16)).foregroundStyle(lavender)
                Text(LocalizedStringKey("Welcome.PrivacyNote"))
                    .font(.system(size: 11)).foregroundStyle(muted).lineSpacing(3)
            }
            .padding(14)
            .background(accent.opacity(0.10), in: RoundedRectangle(cornerRadius: 17, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 17, style: .continuous).stroke(lavender.opacity(0.12), lineWidth: 1))
        }
    }

    private func permissionRow(icon: String, title: String, subtitle: String) -> some View {
        HStack(spacing: 12) {
            iconTile(icon, tint: lavender, size: 37)
            VStack(alignment: .leading, spacing: 3) {
                Text(LocalizedStringKey(title)).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white)
                Text(LocalizedStringKey(subtitle)).font(.system(size: 10)).foregroundStyle(muted)
            }
            Spacer(minLength: 0)
            Image(systemName: "checkmark.circle.fill").font(.system(size: 16)).foregroundStyle(lavender.opacity(0.9))
        }
        .padding(.vertical, 13)
    }

    // MARK: - 5. Today preview
    private var todayPreviewPage: some View {
        pageScroll {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("INNER").font(.system(size: 10, weight: .bold, design: .monospaced)).tracking(3).foregroundStyle(lavender)
                    Text(LocalizedStringKey("Welcome.TodayTitle")).font(.system(size: 26, weight: .bold, design: .rounded)).foregroundStyle(.white)
                    Text(LocalizedStringKey("Welcome.TodaySubtitle")).font(.system(size: 11)).foregroundStyle(muted)
                }
                Spacer()
                Image(systemName: "sun.max.fill").font(.system(size: 19)).foregroundStyle(lavender).padding(12).background(accent.opacity(0.16), in: Circle())
            }

            VStack(alignment: .leading, spacing: 13) {
                HStack {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(LocalizedStringKey("Welcome.StressToday")).font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1.2).foregroundStyle(muted)
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("44%").font(.system(size: 31, weight: .bold, design: .rounded)).foregroundStyle(.white)
                            Text(LocalizedStringKey("Welcome.InBalance")).font(.system(size: 9, weight: .bold)).foregroundStyle(lavender).padding(.horizontal, 8).padding(.vertical, 5).background(accent.opacity(0.22), in: Capsule())
                        }
                    }
                    Spacer()
                    MiniSparkline(points: [0.38, 0.55, 0.46, 0.72, 0.51, 0.77, 0.63], color: lavender).frame(width: 83, height: 34)
                }
                balanceTrack
            }
            .padding(16).background(glass(cornerRadius: 24))

            HStack(spacing: 10) {
                iconTile("moon.stars.fill", tint: lavender, size: 37)
                VStack(alignment: .leading, spacing: 4) {
                    Text(LocalizedStringKey("Welcome.Sleep")).font(.system(size: 12, weight: .bold)).foregroundStyle(.white)
                    Text(LocalizedStringKey("Welcome.SleepScore")).font(.system(size: 10)).foregroundStyle(muted)
                }
                Spacer()
                Text("8h 23m").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
            }
            .padding(14).background(glass(cornerRadius: 21))

            HStack(spacing: 10) {
                previewMetric(title: "Welcome.HeartRate", value: "73", unit: "bpm", icon: "heart.fill")
                previewMetric(title: "Welcome.HRV", value: "42.6", unit: "ms", icon: "waveform.path")
            }
        }
    }

    private var balanceTrack: some View {
        GeometryReader { geometry in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.08))
                Capsule().fill(accent.opacity(0.32)).frame(width: geometry.size.width * 0.55).offset(x: geometry.size.width * 0.20)
                RoundedRectangle(cornerRadius: 2).fill(lavender).frame(width: 10, height: 10).rotationEffect(.degrees(45)).offset(x: geometry.size.width * 0.44 - 5)
            }
        }
        .frame(height: 9)
    }

    private func previewMetric(title: String, value: String, unit: String, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon).font(.system(size: 12)).foregroundStyle(lavender)
            Text(LocalizedStringKey(title)).font(.system(size: 10)).foregroundStyle(muted)
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text(value).font(.system(size: 20, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Text(unit).font(.system(size: 9)).foregroundStyle(muted)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(13).background(glass(cornerRadius: 19))
    }

    // MARK: - Shared pieces
    private func pageScroll<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 19, content: content)
                .padding(.horizontal, 25)
                .padding(.top, 22)
                .padding(.bottom, 20)
                .frame(maxWidth: 520, alignment: .leading)
                .frame(maxWidth: .infinity)
        }
        .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.08))
    }

    private func pageHeading(eyebrow: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(LocalizedStringKey(eyebrow))
                .font(.system(size: 9, weight: .bold, design: .monospaced)).tracking(1.8).foregroundStyle(lavender)
                .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.05))
            Text(LocalizedStringKey(title))
                .font(.system(size: 27, weight: .bold, design: .rounded)).tracking(-0.4).foregroundStyle(.white).fixedSize(horizontal: false, vertical: true)
                .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.13))
            Text(LocalizedStringKey(subtitle))
                .font(.system(size: 12)).lineSpacing(4).foregroundStyle(muted).fixedSize(horizontal: false, vertical: true)
                .modifier(WelcomeEntrance(visible: revealPageContent, delay: 0.21))
        }
    }

    private func iconTile(_ icon: String, tint: Color, size: CGFloat = 43) -> some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.42, weight: .medium))
            .foregroundStyle(tint)
            .frame(width: size, height: size)
            .background(accent.opacity(0.18), in: RoundedRectangle(cornerRadius: size * 0.31, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: size * 0.31, style: .continuous).stroke(tint.opacity(0.17), lineWidth: 1))
    }

    private func glass(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(Color.white.opacity(0.055))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).stroke(.white.opacity(0.105), lineWidth: 1))
            .shadow(color: .black.opacity(0.18), radius: 16, x: 0, y: 8)
    }
}

private struct WelcomeEntrance: ViewModifier {
    let visible: Bool
    let delay: Double

    func body(content: Content) -> some View {
        content
            .opacity(visible ? 1 : 0)
            .offset(y: visible ? 0 : 17)
            .scaleEffect(visible ? 1 : 0.975)
            .animation(.spring(response: 0.62, dampingFraction: 0.82).delay(delay), value: visible)
    }
}

private struct AnimatedSparkline: View {
    let points: [CGFloat]
    let color: Color
    let isVisible: Bool

    var body: some View {
        GeometryReader { geometry in
            SparklinePath(points: points)
                .trim(from: 0, to: isVisible ? 1 : 0)
                .stroke(LinearGradient(colors: [color.opacity(0.55), color], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 2.1, lineCap: .round, lineJoin: .round))
                .animation(.easeOut(duration: 1.05).delay(0.35), value: isVisible)
                .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}

private struct SparklinePath: Shape {
    let points: [CGFloat]

    func path(in rect: CGRect) -> Path {
        Path { path in
            guard points.count > 1 else { return }
            for index in points.indices {
                let point = CGPoint(x: rect.width * CGFloat(index) / CGFloat(points.count - 1), y: rect.height * (1 - points[index]))
                if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
        }
    }
}

private struct BiometricWave: View {
    let accent: Color
    let secondary: Color
    let isAnimating: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !isAnimating)) { timeline in
            let phase = timeline.date.timeIntervalSinceReferenceDate * 1.35
            Canvas { context, size in
                var axis = Path()
                axis.move(to: CGPoint(x: 12, y: size.height * 0.55))
                axis.addLine(to: CGPoint(x: size.width - 12, y: size.height * 0.55))
                context.stroke(axis, with: .color(accent.opacity(0.13)), style: StrokeStyle(lineWidth: 1, dash: [3, 5]))

                for layer in 0..<3 {
                    var path = Path()
                    let amplitude = [22.0, 15.0, 10.0][layer]
                    let frequency = [2.2, 2.8, 1.7][layer]
                    let shift = phase + Double(layer) * 1.25
                    for x in stride(from: 0.0, through: Double(size.width), by: 2.0) {
                        let normalized = x / Double(size.width)
                        let envelope = pow(sin(normalized * .pi), 1.25)
                        let wave = sin(normalized * .pi * frequency + shift) * 0.72 + sin(normalized * .pi * frequency * 1.8 - shift * 0.7) * 0.28
                        let y = Double(size.height) * 0.55 + wave * amplitude * envelope
                        let point = CGPoint(x: CGFloat(x), y: CGFloat(y))
                        if x == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                    context.stroke(path, with: .color(layer == 0 ? accent : secondary.opacity(layer == 1 ? 0.55 : 0.30)), style: StrokeStyle(lineWidth: layer == 0 ? 2.1 : 1.25, lineCap: .round, lineJoin: .round))
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 25, style: .continuous))
    }
}

private struct MiniSparkline: View {
    let points: [CGFloat]
    let color: Color

    var body: some View {
        GeometryReader { geometry in
            Path { path in
                guard points.count > 1 else { return }
                for index in points.indices {
                    let point = CGPoint(x: geometry.size.width * CGFloat(index) / CGFloat(points.count - 1), y: geometry.size.height * (1 - points[index]))
                    if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
                }
            }
            .stroke(LinearGradient(colors: [color.opacity(0.55), color], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
        }
    }
}
