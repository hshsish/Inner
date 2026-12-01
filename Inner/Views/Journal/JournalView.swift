import SwiftUI
import HealthKit

struct JournalView: View {
    @Environment(\.locale) private var appLocale
    private let container: AppContainer
    @State private var selectedFactor: CheckInTag = .caffeine
    @State private var activeFactor: CheckInTag?
    @State private var occurredAt = Date.now
    @State private var amount = 1.0
    @State private var selectedAlcoholDrink = "Beer"
    @State private var selectedPreset: String?
    @State private var note = ""
    @State private var entries: [FactorEntry] = []
    @State private var errorMessage: String?
    @State private var saved = false
    @State private var daylightMinutes: Double?

    init(container: AppContainer) { self.container = container }

    private let factors: [CheckInTag] = [.alcohol, .daylight, .caffeine, .water, .exercise, .outdoors, .illness, .smoking]
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    todayOverview
                    LazyVGrid(columns: columns, spacing: 12) {
                        ForEach(factors, id: \.rawValue) { factor in factorCard(factor) }
                    }
                    historySection
                }
                .padding(.horizontal, 20).padding(.top, 18).padding(.bottom, 36)
            }
            .background(InnerStyle.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .refreshable { load() }
        }
        .tint(InnerStyle.lavender)
        .task { load() }
        .sheet(isPresented: Binding(get: { activeFactor != nil }, set: { if !$0 { activeFactor = nil } })) {
            if let factor = activeFactor { factorDetail(factor).presentationDetents([.large]).presentationDragIndicator(.visible).presentationBackground(InnerStyle.background) }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("YOUR DAILY CONTEXT").font(.system(size: 10, weight: .bold, design: .rounded)).tracking(2.2).foregroundStyle(InnerStyle.lavender)
            Text("Journal").font(.system(size: 32, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
            Text("Track the small things that shape how you feel. Add coffee, water, daylight and everyday moments whenever they happen.")
                .font(.system(size: 13)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
        }
    }

    private var todayOverview: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles").font(.system(size: 19, weight: .medium)).foregroundStyle(InnerStyle.lavender)
                .frame(width: 42, height: 42).background(InnerStyle.lavender.opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 3) {
                Text("Your day, in context").font(.system(size: 14, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                Text("\(todayEntries.count) events recorded today").font(.system(size: 11)).foregroundStyle(InnerStyle.muted)
            }
            Spacer()
            Text(Date.now.formatted(.dateTime.locale(appLocale).weekday(.abbreviated).day().month(.abbreviated)))
                .font(.system(size: 10, weight: .medium)).foregroundStyle(InnerStyle.muted)
        }
        .padding(14).background(InnerStyle.cardBackground())
    }


    private func factorCard(_ factor: CheckInTag) -> some View {
        let value = displayValue(for: factor)
        let tint = statusColor(for: factor)
        let progress = statusProgress(for: factor)
        return Button {
            if factor != .daylight {
                selectedFactor = factor
                activeFactor = factor
                amount = defaultAmount(for: factor)
                occurredAt = .now
                note = ""
                selectedAlcoholDrink = "Beer"
                selectedPreset = nil
            }
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 7) {
                        Image(systemName: symbol(for: factor)).font(.system(size: 17, weight: .medium)).foregroundStyle(accent(for: factor))
                        Text(LocalizedStringKey(title(for: factor))).font(.system(size: 13, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText).lineLimit(1).minimumScaleFactor(0.8)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text(value.0).font(.system(size: 29, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText).contentTransition(.numericText())
                        Text(LocalizedStringKey(value.1)).font(.system(size: 11, weight: .medium)).foregroundStyle(InnerStyle.muted)
                    }
                    HStack(spacing: 5) {
                        Image(systemName: statusIcon(for: factor)).font(.system(size: 15, weight: .bold))
                        Text(LocalizedStringKey(value.2)).font(.system(size: 11, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.8)
                    }.foregroundStyle(tint)
                }
                Spacer(minLength: 0)
                GeometryReader { geometry in
                    let trackHeight: CGFloat = 72
                    let markerY = 7.5 + (trackHeight - 15) * CGFloat(1 - min(1, max(0, progress)))
                    ZStack(alignment: .top) {
                        Capsule().fill(.white.opacity(0.10)).frame(width: 8, height: trackHeight)
                        VStack {
                            Spacer(minLength: 0)
                            Capsule().fill(tint).frame(width: 8, height: max(4, trackHeight * CGFloat(min(1, max(0, progress)))))
                        }.frame(height: trackHeight)
                        Circle().fill(tint).frame(width: 15, height: 15)
                            .overlay(Circle().stroke(InnerStyle.lavender.opacity(0.30), lineWidth: 4))
                            .position(x: geometry.size.width / 2, y: markerY)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(width: 26, height: 82)
            }
            .padding(15).frame(maxWidth: .infinity, minHeight: 142, alignment: .leading)
            .background(InnerStyle.cardBackground())
        }
        .buttonStyle(.plain)
        .disabled(factor == .daylight)
    }

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent entries").font(.system(size: 18, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                Spacer()
                Text("LAST 7 DAYS").font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(InnerStyle.muted)
            }
            if entries.isEmpty {
                Text("Your logged moments will appear here. Tap any card above to add your first entry.")
                    .font(.system(size: 12)).foregroundStyle(InnerStyle.muted).padding(16).frame(maxWidth: .infinity, alignment: .leading).background(InnerStyle.cardBackground())
            } else {
                ForEach(entries) { entry in
                    HStack(spacing: 11) {
                        Image(systemName: symbol(for: entry.factor)).font(.system(size: 15)).foregroundStyle(accent(for: entry.factor)).frame(width: 38, height: 38).background(accent(for: entry.factor).opacity(0.13), in: Circle())
                        VStack(alignment: .leading, spacing: 3) {
                            Text(LocalizedStringKey(title(for: entry.factor))).font(.system(size: 13, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                            Text(entry.occurredAt.formatted(.dateTime.locale(appLocale).weekday(.abbreviated).hour().minute())).font(.system(size: 10)).foregroundStyle(InnerStyle.muted)
                            if let note = entry.note, !note.isEmpty { Text(localizedEntryNote(note)).font(.system(size: 11)).foregroundStyle(InnerStyle.muted) }
                        }
                        Spacer()
                        if let amount = entry.amount { Text("\(amount.formatted(.number.precision(.fractionLength(0...1)))) \(localizedUnit(entry.unit ?? ""))").font(.system(size: 11, weight: .medium)).foregroundStyle(InnerStyle.mint) }
                        Button { delete(entry) } label: { Image(systemName: "trash").font(.system(size: 12)).foregroundStyle(InnerStyle.muted) }.buttonStyle(.plain)
                    }
                    .padding(13).background(InnerStyle.cardBackground())
                }
            }
        }
    }

    private func factorDetail(_ factor: CheckInTag) -> some View {
        let config = measurement(for: factor)
        return ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Spacer()
                    Image(systemName: symbol(for: factor)).font(.system(size: 23)).foregroundStyle(accent(for: factor))
                    Text(LocalizedStringKey(title(for: factor))).font(.system(size: 20, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
                    Spacer()
                    Button { activeFactor = nil } label: { Image(systemName: "xmark").font(.system(size: 14, weight: .semibold)).foregroundStyle(InnerStyle.primaryText).frame(width: 36, height: 36).background(InnerStyle.surface.opacity(0.85), in: Circle()) }
                }
                HStack(spacing: 0) {
                    statColumn(title: "RECORDED TODAY", value: todaySummary(for: factor))
                    Spacer()
                    statColumn(title: "DAILY REFERENCE", value: localizedReference(config.reference))
                }
                Rectangle().fill(InnerStyle.primaryText.opacity(0.10)).frame(height: 1)
                if !config.presets.isEmpty {
                    Text("QUICK ADD").font(.system(size: 10, weight: .bold)).tracking(1.4).foregroundStyle(InnerStyle.muted)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 9) {
                        ForEach(config.presets, id: \.0) { preset in
                            Button { amount = preset.1; selectedPreset = preset.0; if factor == .alcohol { selectedAlcoholDrink = preset.0 } } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(LocalizedStringKey(preset.0)).font(.system(size: 13, weight: .semibold)).foregroundStyle(InnerStyle.primaryText)
                                    if factor != .exercise { Text("\(preset.1.formatted(.number.precision(.fractionLength(0...1)))) \(localizedUnit(config.unit))").font(.system(size: 10)).foregroundStyle(InnerStyle.muted) }
                                }.frame(maxWidth: .infinity, alignment: .leading).padding(12).background(InnerStyle.lavender.opacity((selectedPreset == preset.0) ? 0.22 : 0.09), in: RoundedRectangle(cornerRadius: 14)).overlay(RoundedRectangle(cornerRadius: 14).stroke(InnerStyle.lavender.opacity((selectedPreset == preset.0) ? 0.55 : 0.12), lineWidth: 1))
                            }.buttonStyle(.plain)
                        }
                    }
                }
                if factor == .alcohol {
                    Text("SELECTED: \(String(localized: String.LocalizationValue(selectedAlcoholDrink), locale: appLocale).uppercased())")
                        .font(.system(size: 10, weight: .bold)).tracking(1.2).foregroundStyle(InnerStyle.lavender)
                }
                HStack(spacing: 22) {
                    amountButton("minus") { amount = max(0, amount - config.step) }
                    VStack(spacing: 2) {
                        Text(amount.formatted(.number.precision(.fractionLength(0...1)))).font(.system(size: 30, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText).contentTransition(.numericText())
                        Text(LocalizedStringKey(config.unit)).font(.system(size: 12)).foregroundStyle(InnerStyle.muted)
                    }.frame(minWidth: 100)
                    amountButton("plus") { amount += config.step }
                }.frame(maxWidth: .infinity).padding(.vertical, 5)
                TextField("Add a note (optional)", text: $note).font(.system(size: 13)).padding(13).background(InnerStyle.surface, in: RoundedRectangle(cornerRadius: 13))
                if let errorMessage { Text(errorMessage).font(.system(size: 11)).foregroundStyle(.red) }
                Button { save(factor: factor, unit: config.unit) } label: {
                    HStack { Image(systemName: saved ? "checkmark" : "plus"); Text(saved ? "Added" : "Add entry") }
                        .font(.system(size: 15, weight: .semibold)).foregroundStyle(.white).frame(maxWidth: .infinity).padding(.vertical, 15)
                        .background(LinearGradient(colors: [InnerStyle.lavender, InnerStyle.blue], startPoint: .leading, endPoint: .trailing), in: Capsule())
                }.buttonStyle(.plain)
                Text(LocalizedStringKey(description(for: factor))).font(.system(size: 12)).foregroundStyle(InnerStyle.muted).lineSpacing(3)
            }.padding(22)
        }
        .background { InnerStyle.todayBackground().ignoresSafeArea() }
    }

    private func statColumn(title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(LocalizedStringKey(title)).font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(InnerStyle.muted)
            Text(value).font(.system(size: 19, weight: .semibold, design: .rounded)).foregroundStyle(InnerStyle.primaryText)
        }
    }

    private func amountButton(_ icon: String, action: @escaping () -> Void) -> some View {
        Button { withAnimation(.snappy(duration: 0.18), action) } label: {
            Image(systemName: icon).font(.system(size: 19, weight: .semibold)).foregroundStyle(.white).frame(width: 48, height: 48).background(LinearGradient(colors: [InnerStyle.lavender, InnerStyle.blue], startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
        }.buttonStyle(.plain)
    }

    private var todayEntries: [FactorEntry] { entries.filter { Calendar.current.isDateInToday($0.occurredAt) } }
    private func displayValue(for factor: CheckInTag) -> (String, String, String) {
        let total = totalAmount(for: factor)
        let count = todayEntries.filter { $0.factor == factor }.count
        switch factor {
        case .caffeine: return (total.formatted(.number.precision(.fractionLength(0))), "mg", caffeineStatus(total))
        case .water: return (total.formatted(.number.precision(.fractionLength(0))), "ml", waterStatus(total))
        case .alcohol: return ("\(Int(total))", "drinks", total == 0 ? "Excellent" : total <= 1 ? "Low" : "High")
        case .smoking: return ("\(Int(total))", "cigarettes", total == 0 ? "Excellent" : total <= 5 ? "Recorded" : "High")
        case .daylight: return (daylightMinutes.map { "\(Int($0.rounded()))" } ?? "—", "min", daylightMinutes.map { $0 >= 20 ? "Excellent" : $0 > 0 ? "A little" : "No data" } ?? "No data")
        case .exercise: return (total.formatted(.number.precision(.fractionLength(0))), "min", total == 0 ? "Not recorded" : total < 30 ? "A little" : total < 60 ? "Good" : "Excellent")
        case .outdoors: return ("\(count)", "entries", count == 0 ? "Add activity" : "Good")
        case .illness: return ("\(count)", "entries", count == 0 ? "Excellent" : "Recorded")
        default: return ("\(count)", "entries", count == 0 ? "Not recorded" : "Recorded")
        }
    }
    private func totalAmount(for factor: CheckInTag) -> Double {
        todayEntries
            .filter { entry in
                entry.factor == factor && (factor != .exercise || entry.unit == "min")
            }
            .compactMap(\.amount)
            .reduce(0, +)
    }

    private func caffeineStatus(_ value: Double) -> String { value == 0 ? "Excellent" : value <= 200 ? "Good" : value <= 400 ? "Moderate" : "High" }
    private func waterStatus(_ value: Double) -> String { value == 0 ? "Low" : value < 1000 ? "Low" : value < 2000 ? "Moderate" : "Good" }
    private func statusColor(for factor: CheckInTag) -> Color {
        let value = displayValue(for: factor)
        if value.2 == "Excellent" || value.2 == "Good" { return InnerStyle.mint }
        if value.2 == "High" || value.2 == "Low" { return InnerStyle.peach }
        if value.2 == "No data" || value.2 == "Not recorded" { return InnerStyle.muted }
        return InnerStyle.blue
    }
    private func statusIcon(for factor: CheckInTag) -> String {
        let status = displayValue(for: factor).2
        return status == "Excellent" || status == "Good" ? "arrow.down.circle.fill" : status == "High" || status == "Low" ? "arrow.down.circle.fill" : "checkmark.circle.fill"
    }
    private func statusProgress(for factor: CheckInTag) -> Double {
        let total = totalAmount(for: factor)
        switch factor {
        case .caffeine: return min(1, total / 400)
        case .water: return min(1, total / 2000)
        case .alcohol: return min(1, total / 3)
        case .smoking: return min(1, total / 20)
        case .daylight: return min(1, (daylightMinutes ?? 0) / 20)
        case .exercise: return min(1, total / 60)
        default: return min(1, Double(todayEntries.filter { $0.factor == factor }.count) / 5)
        }
    }
    private func todaySummary(for factor: CheckInTag) -> String { let v = displayValue(for: factor); return "\(v.0) \(localizedUnit(v.1))" }
    private func localizedReference(_ value: String) -> String {
        switch value {
        case "400 mg": return "400 \(localizedUnit("mg"))"
        case "60 min": return "60 \(localizedUnit("min"))"
        case "No alcohol goal", "Personal goal", "Apple Watch", "Daily total", "Personal tracking":
            return String(localized: String.LocalizationValue(value), locale: appLocale)
        default: return value
        }
    }
    private func defaultAmount(for factor: CheckInTag) -> Double { factor == .caffeine ? 95 : factor == .water ? 250 : factor == .smoking ? 1 : 1 }
    private func measurement(for factor: CheckInTag) -> (unit: String, reference: String, step: Double, presets: [(String, Double)]) {
        switch factor {
        case .caffeine: return ("mg", "400 mg", 10, [("Espresso", 65), ("Americano", 95), ("Cappuccino", 75), ("Tea", 40), ("Energy drink", 80), ("Cola", 34)])
        case .water: return ("ml", "Personal goal", 50, [("Glass", 250), ("Large glass", 350), ("Bottle", 500), ("Large bottle", 750)])
        case .daylight: return ("min", "Apple Watch", 5, [])
        case .exercise: return ("min", "60 min", 10, [("Walk", 15), ("Workout", 30), ("Run", 20), ("Cycling", 30), ("Yoga", 20), ("Other activity", 15)])
        case .smoking: return ("cigarettes", "Daily total", 1, [("1 cigarette", 1), ("5 cigarettes", 5), ("10 cigarettes", 10)])
        case .alcohol: return ("drinks", "No alcohol goal", 1, [("Beer", 1), ("Wine", 1), ("Cocktail", 1)])
        default: return ("events", "Personal tracking", 1, [("One event", 1), ("Two events", 2)])
        }
    }
    private func localizedUnit(_ unit: String) -> String {
        String(localized: String.LocalizationValue(unit), locale: appLocale)
    }

    /// Localizes app-generated labels stored in older journal notes while
    /// preserving any free-form text entered by the user.
    private func localizedEntryNote(_ note: String) -> String {
        let knownLabels: Set<String> = [
            "Beer", "Wine", "Cocktail", "Espresso", "Americano", "Cappuccino",
            "Tea", "Energy drink", "Cola", "Glass", "Large glass", "Bottle",
            "Large bottle", "Walk", "Workout", "Run", "Cycling", "Yoga",
            "Other activity", "1 cigarette", "5 cigarettes", "10 cigarettes",
            "One event", "Two events"
        ]
        let parts = note.components(separatedBy: " · ")
        guard let first = parts.first, knownLabels.contains(first) else { return note }
        let translated = String(localized: String.LocalizationValue(first), locale: appLocale)
        return ([translated] + parts.dropFirst()).joined(separator: " · ")
    }
    private func title(for factor: CheckInTag) -> String {
        switch factor { case .work: "Work"; case .exercise: "Activity"; case .social: "Social"; case .relax: "Rest"; case .poorSleep: "Poor sleep"; case .caffeine: "Caffeine"; case .outdoors: "Outdoors"; case .mindfulness: "Mindfulness"; case .alcohol: "Alcohol"; case .illness: "Feeling unwell"; case .screenTime: "Screen time"; case .other: "Other"; case .water: "Water"; case .daylight: "Daylight"; case .smoking: "Smoking" }
    }
    private func symbol(for factor: CheckInTag) -> String {
        switch factor { case .work: "briefcase.fill"; case .exercise: "figure.run"; case .social: "person.2.fill"; case .relax: "moon.zzz.fill"; case .poorSleep: "bed.double.fill"; case .caffeine: "cup.and.saucer.fill"; case .outdoors: "leaf.fill"; case .mindfulness: "wind"; case .alcohol: "wineglass.fill"; case .illness: "cross.case.fill"; case .screenTime: "iphone"; case .other: "ellipsis"; case .water: "drop.fill"; case .daylight: "sun.max.fill"; case .smoking: "smoke.fill" }
    }
    private func accent(for factor: CheckInTag) -> Color {
        switch factor { case .alcohol: InnerStyle.peach; case .caffeine: InnerStyle.lavender; case .water: InnerStyle.blue; case .daylight, .outdoors: InnerStyle.mint; case .smoking: InnerStyle.peach; default: InnerStyle.lavender }
    }
    private func description(for factor: CheckInTag) -> String {
        switch factor { case .caffeine: "Record coffee, tea and other caffeinated drinks to explore how caffeine timing relates to your sleep and daily energy."; case .water: "Keep a simple record of water intake throughout the day. Your entries are personal tracking data, not a hydration prescription."; case .daylight: "Daylight is collected automatically from Apple Watch when supported and authorized."; case .smoking: "Record the number of cigarettes smoked today. Entries reset with each new day."; case .alcohol: "Record alcoholic drinks to explore possible relationships with sleep, recovery and how you feel."; default: "Add this moment whenever it happens. INNER can use your journal entries to help you explore patterns in your wellbeing." }
    }
    private func save(factor: CheckInTag, unit: String) {
        do {
            let savedNote: String? = factor == .alcohol ? ([selectedAlcoholDrink, note].filter { !$0.isEmpty }.joined(separator: " · ")) : (note.isEmpty ? nil : note)
            try container.factorEntryRepository.add(factor: factor, at: occurredAt, amount: amount, unit: unit, note: savedNote)
            load(); saved = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) { saved = false; activeFactor = nil }
        } catch { errorMessage = error.localizedDescription }
    }
    private func load() {
        let start = Calendar.current.date(byAdding: .day, value: -6, to: Calendar.current.startOfDay(for: .now)) ?? .now
        do { entries = try container.factorEntryRepository.fetch(from: start, through: .now) } catch { errorMessage = error.localizedDescription }; loadDaylight(start: Calendar.current.startOfDay(for: .now))
    }
    private func loadDaylight(start: Date) {
        guard HKHealthStore.isHealthDataAvailable(), let type = HKObjectType.quantityType(forIdentifier: .timeInDaylight) else { daylightMinutes = nil; return }
        let store = HKHealthStore()
        let predicate = HKQuery.predicateForSamples(withStart: start, end: .now, options: .strictStartDate)
        let query = HKStatisticsQuery(quantityType: type, quantitySamplePredicate: predicate, options: .cumulativeSum) { _, statistics, error in
            let minutes = statistics?.sumQuantity()?.doubleValue(for: .minute())
            DispatchQueue.main.async {
                if let minutes, error == nil { daylightMinutes = minutes } else { daylightMinutes = nil }
            }
        }
        store.execute(query)
    }

    private func delete(_ entry: FactorEntry) { do { try container.factorEntryRepository.delete(id: entry.id); load() } catch { errorMessage = error.localizedDescription } }
}
