# Engineering history

This document preserves completed work from the former `CODE_AUDIT_FIXES.md` audit log. It is a historical summary, not a list of current defects or open tasks.

## Code audit and runtime improvements (2026-08-04)

### Academic cache and marks

- Fixed Marks & Grades cache clearing so semester-scoped marks snapshots and in-memory values are removed with the cache bucket.
- Guarded weighted class-average calculations against zero denominators.
- Scoped user-entered class averages by register number and rejected invalid or non-finite values.

### Lifecycle, logging, and persistence

- Added weak WebKit script-message handling and teardown of WebView delegates and handlers on sign-out.
- Made logger buffer access thread-safe; moved debug logs to the app caches directory and disabled file instrumentation in release builds.
- Coalesced cache persistence, serialized encoding and disk writes off the main thread, and prevented stale restores from overwriting newer data.
- Replaced a repeating debug-console timer with a cancellable view-scoped task.

### SwiftUI, accessibility, and performance

- Migrated to current navigation, tab, styling, section, and change-observation APIs.
- Added stable identity for profile and quiz review rows and accessibility labels for image-only controls.
- Added async refresh adapters, Dynamic Type scaling, and cached staff portrait decoding.
- Isolated high-churn sync state in `DataManagerSyncState` and removed an unused performance placeholder.

### Dashboard, widgets, notifications, and personalization

- Added Home cockpit cards for next class, upcoming exam, attendance risk, and marks insights.
- Expanded widget layouts and the shared app-group snapshot; added deep links and App Intents for selected actions.
- Added local class, exam, and attendance notifications with configurable timing, quiet hours, and attendance target behavior.
- Added appearance, accent color, dashboard layout/card selection, attendance target, and percentage display preferences.

### Profile and app integration

- Unified the app and widget App Group entitlement.
- Simplified profile navigation into focused hubs and settings rows.
- Improved share-sheet presentation by resolving the active foreground scene and visible controller.
- Kept app build metadata monotonic for the release at the time of the audit.

## Verification recorded in the original audit

- `git diff --check` passed at that time.
- The simulator build could not complete because the local CoreSimulator service was unavailable; no source diagnostic was reported.
- Runtime profiling with Instruments was recommended for WebView, cache, and image-memory behavior.
