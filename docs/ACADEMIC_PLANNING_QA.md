# Academic planning verification

Use the **VIT Connect** scheme for the app and widget builds. The unsigned device build checks compilation. The iPhone simulator can run the unit target without a VTOP account.

The fixture UI suite checks Finals Plan at standard and accessibility text sizes, attendance and GPA persistence after relaunch, the FFCS duplicate-slot warning, and exclusion of unselected terms from the report preview. These checks use synthetic data.

The unsigned build passed. On December 3, 2026, the iPhone 17 simulator run passed all 13 unit tests and all six planning UI tests. Earlier iPhone SE screenshots covered Finals Plan at both text sizes and Attendance Planner with a saved plan. Live VTOP and signed-device checks below are still pending.

| Feature | Check before release |
| --- | --- |
| Finals Plan | Sign in with a student account, refresh two semesters separately and compare each course against VTOP. Check a posted zero, an unposted mark, a course with more than one final, and a dated exam whose start is reported in campus time. Change a target, relaunch offline, and confirm it stays with its original term and account. |
| Attendance Planner | Save a weekly plan, add attended and missed classes, and compare the projected percentage and recovery with the course totals. Relaunch and verify the baseline and weeks persist. |
| GPA scenarios | Save two different grade combinations, compare semester GPA and projected CGPA, and check that tapping each scenario restores its inputs. |
| FFCS and timetable exchange | Create drafts with duplicate tokens and overlapping periods. Share and import a draft on another installation. Export a timetable immediately after changing terms and check the file contains the intended term and no registration number in its name. |
| Reports and trends | Share only a selected term. Check the text export with course details off and on, and verify the image contains only the term estimate. Refresh twice on one day and once on a later day, then clear the relevant cache and verify the series is removed. |
| Tasks and exam reminders | On a signed device, allow notifications, schedule a task reminder, edit the time, then complete and delete the task. Check the next recurring occurrence. Change exam presets and confirm obsolete alerts are removed. |
| Lock Screen | Add the inline and rectangular widgets on a signed device. Confirm the next-class time and privacy behavior, then tap through to the timetable. |

Run live checks with the student entering their own VTOP credentials. Use redacted fixtures or screenshots when recording any result. Leave product ideas and maintenance proposals in the roadmap until they are separately scheduled.
