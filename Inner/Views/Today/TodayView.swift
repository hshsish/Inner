import SwiftUI

struct TodayView: View {
    @Environment(\.locale) private var appLocale
    private let container: AppContainer

    @State private var viewModel: TodayViewModel

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(
            initialValue: TodayViewModel(
                dateProvider: container.dateProvider,
                healthRepository: container.healthRepository,
                checkInRepository: container.checkInRepository,
                baselineRepository: container.baselineRepository
            )
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 24) {
                    header

                    TodayHealthSection(health: viewModel.state?.health, baselines: viewModel.baselines, healthKitService: container.healthKitService, sleepPreloadStore: container.sleepPreloadStore)

                    CheckInButton {
                        container.router.show(AppRoute.morningCheckIn)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 18)
                .padding(.bottom, 34)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background { todayGradientBackground.ignoresSafeArea(edges: .all) }
            .scrollContentBackground(.hidden)
            .contentMargins(.top, 0, for: .scrollContent)
            .toolbar(.hidden, for: .navigationBar)
            .toolbarBackground(.hidden, for: .navigationBar)
            .refreshable { await viewModel.refresh() }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { todayGradientBackground.ignoresSafeArea(edges: .all) }
        .toolbar(.hidden, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .task { await viewModel.load() }
    }

    private var todayGradientBackground: some View {
        InnerStyle.todayBackground()
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 7) {
                Text("INNER")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .tracking(3.2)
                    .foregroundStyle(InnerStyle.lavender)

                HStack(spacing: 7) {
                    Text("Your health")
                        .font(.system(size: 31, weight: .semibold, design: .rounded))
                        .foregroundStyle(InnerStyle.primaryText)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)

                Text("Signals from your body")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(InnerStyle.muted)

                Text(viewModel.date.formatted(.dateTime.locale(appLocale).weekday(.wide).month(.wide).day()))
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(InnerStyle.muted)
                    .textCase(.uppercase)
                    .tracking(1.1)
            }

            Spacer()

            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [InnerStyle.lavender.opacity(0.32), InnerStyle.blue.opacity(0.08), .clear],
                            center: .center,
                            startRadius: 4,
                            endRadius: 48
                        )
                    )
                    .frame(width: 88, height: 88)
                Circle()
                    .stroke(InnerStyle.primaryText.opacity(0.12), lineWidth: 1)
                    .frame(width: 58, height: 58)
                Image(systemName: "sparkle")
                    .font(.system(size: 25, weight: .light))
                    .foregroundStyle(
                        LinearGradient(colors: [InnerStyle.lavender, InnerStyle.blue], startPoint: .topLeading, endPoint: .bottomTrailing)
                    )
            }
        }
        .padding(.bottom, 2)
    }
}
