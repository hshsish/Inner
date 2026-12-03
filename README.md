# INNER

**INNER** is a personal wellness and health analytics app for iOS, designed to help users better understand their physical and emotional well-being through daily check-ins and health data.

The app combines Apple Health metrics, personal mood and energy tracking, sleep analysis, and health insights in one place.

## Features

### Daily Well-being
- Daily mood, energy, and stress check-ins.
- Overview of daily health metrics.
- Stress and well-being indicators.
- Personalized daily focus.

### Apple Health Integration
INNER uses HealthKit to access health and activity data, including:

- Sleep analysis and sleep stages.
- Heart rate and resting heart rate.
- Heart rate variability (HRV).
- Respiratory rate.
- Steps.
- Active energy.

### Sleep Analysis
- Sleep duration and sleep-stage visualization.
- Sleep timeline.
- Detailed sleep information.
- Sleep data caching and preloading for a smoother experience.

### Health Analytics
- Historical health data and trends.
- Baseline comparisons.
- Metric deviation analysis.
- Health insights based on available data.

### Personal Journal
- Daily journal entries.
- Tracking personal factors that may affect well-being.
- Mood and energy history.

### Apple Watch
- Dedicated watchOS companion app.
- Health data synchronization between iPhone and Apple Watch.
- Apple Watch widgets and complications.

### Widgets
- iOS Home Screen widgets.
- Health metric snapshots.
- Apple Watch widgets.

### Localization
The app supports three languages:
- English
- Russian
- Spanish

## Tech Stack

- **Language:** Swift
- **UI:** SwiftUI
- **Health Data:** HealthKit
- **Charts:** Swift Charts
- **Concurrency:** Swift Concurrency
- **Persistence:** SwiftData
- **Widgets:** WidgetKit
- **Watch App:** watchOS
- **IDE:** Xcode

## Project Structure

```text
INNER/
├── Configuration/
├── Inner.xcodeproj/
├── Inner/
│   ├── Analytics/
│   ├── App/
│   ├── Assets.xcassets/
│   ├── Baseline/
│   ├── Design/
│   ├── Domain/
│   ├── Persistence/
│   ├── Synchronization/
│   ├── Views/
│   ├── en.lproj/
│   ├── es.lproj/
│   └── ru.lproj/
├── InnerTests/
├── InnerUITests/
├── InnerWatch/
├── InnerWatchWidgets/
└── InnerWidget/
```

## Getting Started

1. Clone the repository:

```bash
git clone https://github.com/hshsish/Inner.git
```

2. Open the project:

```bash
cd Inner
open Inner.xcodeproj
```

3. Select the `Inner` scheme in Xcode.

4. Configure your development team and code signing settings.

5. Run the application on a compatible iPhone or simulator.

To use Apple Health features, run the app on a physical device and grant the requested HealthKit permissions.

## Apple Health Permissions

INNER requests access to supported health data through HealthKit.

Health data availability depends on:
- Device capabilities.
- Data recorded by Apple Health and connected devices.
- Permissions granted by the user.

## Testing

The repository includes:
- Unit tests.
- UI tests.
- Tests for analytics and baseline calculations.

## Repository

[GitHub — hshsish/Inner](https://github.com/hshsish/Inner)

---

**INNER — Understand your body. Understand yourself.**
## Screenshots

<p align="center">
  <img src="screenshots/today.PNG" width="220" alt="Home Screen" />
  <img src="screenshots/history.PNG" width="220" alt="Water Parameters" />
  <img src="screenshots/Insights.PNG" width="220" alt="Aquatic Life" />
</p>

<p align="center">
  <img src="screenshots/Journal.PNG" width="220" alt="Events and Reminders" />
  <img src="screenshots/settings.PNG" width="220" alt="Analytics and Insights" />
</p>
