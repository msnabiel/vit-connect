# SwiftData migration status and plan

## Current state

VIT Connect persists VTOP data through the legacy JSON cache in Application Support. Courses, timetable, marks, and cumulative marks have semester-keyed dictionaries; attendance, exams, and marks reports are also stored in the legacy cache.

The app includes `VTOPSwiftDataStore` as a durable, queryable layer. The store imports legacy semester maps, is upserted after cache persistence, and exposes semester caches. Existing JSON remains in use as part of the migration; the migration is not complete and the JSON cache has not been removed.

## Implemented

- One `VTOPSemesterSnapshotRecord` stores encoded semester arrays per semester ID.
- Existing semester-keyed JSON maps are imported when no SwiftData record exists for that ID.
- The selected semester is upserted after successful cache persistence.
- Credentials remain in Keychain; settings remain in UserDefaults/AppStorage.

## Remaining phases

1. Add a `dataVersion` and freshness metadata to each snapshot.
2. Read semester data from SwiftData first, then fall back to JSON.
3. Split frequently queried entities into SwiftData models with stable identities.
4. Add predicates for course search, attendance filters, grade history, and reminders.
5. Remove the legacy JSON cache after migration and recovery tests pass.

## Important behavior

The app must only create records for semesters actually fetched. The semester picklist is not proof that a student attended every listed term. A full sync still fetches the selected semester only; an explicit all-semesters sync should be added later with rate-limit protection.
