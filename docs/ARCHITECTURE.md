# Architecture

## Targets and responsibilities

- `ios-vtop-chennai/`: iOS app, SwiftUI screens, domain models, portal/session orchestration, cache, preferences, and persistence.
- `VTOPGlanceWidgetExtension/`: WidgetKit and Live Activity presentation.
- `Shared/`: models shared by the app and extension, including the Live Activity attributes.
- `ios-vtop-chennaiTests/` and `ios-vtop-chennaiUITests/`: unit and UI tests.

## App code areas

- `Views/`: screens and screen-specific presentation.
- `Views/Components/`: reusable dashboard and navigation components.
- `Models/`: VTOP and local domain values.
- `ViewModels/`: authentication, synchronization, and academic data coordination.
- `Helpers/`: cache, schedule derivation, deep links, timetable sharing, and UI support.
- `Services/`: notifications, widgets/Live Activity, intents, personalization, and device authentication.
- `Persistence/`: SwiftData academic snapshot store.

## Data and sync flow

VTOP access is driven by the WebKit login/session integration and coordinated through the authentication and data manager types. Fetched values are decoded into domain models, published to SwiftUI screens, and persisted for offline use. Derived schedule and dashboard snapshots are shared with extensions through the App Group. Notifications are scheduled locally from available academic data and user preferences.

The legacy JSON cache remains part of the persistence path while SwiftData migration is validated. Credentials use Keychain; settings use UserDefaults/AppStorage; notes, to-dos, and friend timetable imports use local persistence subject to Cache Management settings. See [SwiftData migration](SWIFTDATA_MIGRATION.md) for the source-of-truth transition plan.

## Platform integrations

- WebKit: VTOP sign-in and portal session.
- Keychain: saved credentials.
- SwiftData and JSON files: academic snapshots during migration.
- App Group: widget and Live Activity snapshot sharing.
- WidgetKit, ActivityKit, UserNotifications, App Intents, LocalAuthentication: system surfaces and device features.

## Data handling principles

- Do not add real VTOP credentials or student records to source, fixtures, screenshots, or logs.
- Avoid exposing credentials or sensitive profile values to Spotlight, widgets, notifications, or shared exports.
- Only persist semester snapshots for semesters actually fetched; an available semester picker is not proof of a student's attendance in that semester.
- Prefer native SwiftUI and Apple frameworks unless a concrete requirement is unmet.
