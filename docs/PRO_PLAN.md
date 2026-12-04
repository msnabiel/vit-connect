# VIT Connect planning features

These features help students plan their courses and exams. All features are free and run on device using local inputs, imported files, or data from the app’s existing VTOP sync.

## Scope and access

| Feature | Release | Access |
| --- | --- | --- |
| Single-course final score projection | V1 | Free |
| Cross-course Finals Plan and recalculation after refresh | V1 | Free |
| Local timetable comparison and file sharing | Existing | Free |
| Saved GPA and CGPA scenarios | Implemented | Free |
| Saved multi-week attendance plans | Implemented with manual weekly counts | Free |
| FFCS drafts, local comparison, and clash checking | Implemented | Free |
| Grade history term estimates, academic reports and share cards | Implemented | Free |
| Historical attendance and assessment trends from local refreshes | Implemented | Free |
| Daily and weekly recurring study tasks with local reminders | Implemented | Free |
| Lock Screen next-class widgets and exam notification presets | Implemented | Free |

Keep existing academic screens, GPA calculator, basic reminders, timetable imports and notes available.

## 1. Finals Plan

1. **Single-course calculator.** Open Profile → Performance → Finals Plan. Start from a current course or enter scores manually. The student confirms weighted points before the final, target points out of 100, and final weight. Show the required final percentage, whether the weighted target is already met, or whether it is out of reach. This initial implementation is in the repo.
2. **Reliable inputs.** Verify posted and unposted mark statuses against redacted fixtures. Identify finals using assessment metadata where available. Match exam and course records within the same semester and course instance. Show the source and last sync time. Missing weights or ambiguous matches should prompt manual confirmation.
3. **Across courses.** Save targets by account, semester, and course. Recalculate from the latest available snapshot after sync. Show upcoming exams in date order and flag courses where the target requires a high final score or has become unreachable. Explain each result with its inputs and avoid comparing absolute grades with relative grades.
4. **Acceptance.** A recorded zero remains zero. Missing data stays unknown. Manual editing works offline. Account and semester changes never reuse another student’s targets. The feature makes no claims about passing or letter grades based on weighted score alone.

## Current implementation status

Finals Plan is available from Performance. It lists course targets for the selected semester using the marks report, timetable catalog where cached, and exam schedule. Targets and manual overrides are saved on device by account, semester, and course code. Multiple final assessment rows require a manual final weight.
