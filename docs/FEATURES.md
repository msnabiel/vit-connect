# Feature guide

This guide reflects the app implementation in `ios-vtop-chennai/` and the widget extension. It describes repository behavior; App Store availability may differ by release.

## Academic overview

- Home dashboard summarizes today's/next class, upcoming exams, attendance and marks insights, sync freshness, and a configurable CGPA target.
- Attendance and marks can be browsed by semester with course and assessment details. Attendance risk uses the student's configured threshold. Marks support assessment weightage and locally saved class-average inputs.
- Grade history, semester GPA calculation, and target-CGPA calculations support academic planning. Students can save named GPA scenarios on device, compare semester GPA and projected CGPA, and reload a scenario into the calculator.
- Finals Plan shows course score targets and available final exam dates for the selected semester. It uses posted marks and available weights, with editable inputs for incomplete data. Access is free.
- Attendance Planner saves course plans from the current attendance totals. Students enter planned attended and missed classes per week to see projected attendance and the consecutive classes needed to recover to their target.
- Academic Report charts estimated term GPA from grade history. Students choose which terms to share as a text report or a GPA summary card. Course codes and grades are optional in the text report.
- Academic Trends charts attendance and posted assessment totals by semester from daily refresh snapshots saved on the device. History starts with the first refresh after the feature is installed.
- FFCS Planner saves local registration drafts, checks repeated slots and overlapping periods in the loaded timetable grid, and compares matching course and slot choices. Drafts can be exchanged as text.
- Courses, timetable, exam schedule, event hub, and academic search provide course and schedule navigation. Search includes courses, marks, exams, and events.
- Student account views include profile details, portal credentials/rank, and payment receipts.

## Planning and campus tools

- Notes and to-dos are stored locally. Entries can link to a course, and dated tasks can repeat daily or weekly and have an optional local reminder. Completing a recurring task moves the due date and reminder to the next occurrence.
- NPTEL quiz content is bundled with the app. Games are available from the learning area.
- Staff information and a study-materials link are available in Campus & Community.
- Students can import a friend's timetable from a JSON file, rename or remove imports, browse those schedules, and compare course overlap and shared free slots. Timetable files are user-shared; there is no account-based timetable sharing service.

## Widgets, notifications, and shortcuts

- WidgetKit provides a Home Screen glance widget and inline and rectangular Lock Screen layouts for the next class. Tapping a Lock Screen layout opens the timetable.
- A Live Activity can present class context.
- Local notifications cover classes, exams, attendance warnings, and user-entered tasks. Class lead time, next-exam reminder presets, attendance threshold, and quiet hours are configurable.
- App Intents and deep links expose selected actions such as next class, attendance, and refresh.

## Personalization, privacy, and offline use

- Personalization includes System/Light/Dark appearance, accent color, dashboard layout and visible cards, attendance threshold, and percentage display.
- Optional Face ID/passcode app lock is available when supported by the device.
- VTOP sign-in uses WebKit. Saved credentials are held in Keychain. Academic snapshots and user-selected local data can be cached for offline use and managed in Cache Management.
- Widgets and search should not expose sensitive profile or portal credential values.

## Current limitations

- A full sync fetches the selected semester; an all-semester network sync is not implemented.
- Some VTOP views or campuses may not be available through the current integration. The Profile screen identifies VIT Bhopal and VIT Vellore support as coming soon.
- Assignment due dates are not sourced from VTOP because the app does not have stable due-date data for them.
- Friends' timetables are imported as files rather than synchronized between accounts.
- SwiftData is being introduced alongside the legacy JSON cache; see [migration status](SWIFTDATA_MIGRATION.md).
