# CaterPro UI/UX redesign – change notes

Only the presentation layer was changed. Models, provider, Hive boxes, calculations,
backup/restore, PDF generation, notifications and calendar logic are untouched.

## New design system
- `lib/theme/cp_design.dart` – palette (light + dark), spacing, radii, text styles, `cpMoney()` (Indian digit grouping, display only).
- `lib/theme/cp_theme.dart` – Material theme built from the palette (inputs, buttons, dialogs, sheets, switches, snackbars, page transitions).
- `lib/widgets/cp_widgets.dart` – reusable components: card, page header, chips, metrics, animated amount/progress, empty state, segmented control, filter chips, search field, entrance animation.
- `lib/widgets/cp_nav_bar.dart` – bottom navigation with animated selection and centre "add" action.

## Screens
Dashboard, Works, Add Work (and the legacy add/edit sheets), Work Details, Expenses, Reports, Calendar, Settings.

## Additions (UI only, all from existing data)
- Works: month filter chip; summary follows the selected month using the existing `moneyFlowForMonth`.
- Expenses: category breakdown from the existing `expenseByCategory`.
- Reports: six-month income vs expenses chart, previous-month comparison, expense breakdown for the selected month.
- Calendar: upcoming works, month stats, tappable events; earliest navigable date widened from 2025 to 2020.
- Dashboard / Calendar events open Work Details.

## Files modified
main.dart, screens/* (all 8), test/widget_test.dart (replaced the default counter test, which could not pass).
## Files added
theme/cp_design.dart, theme/cp_theme.dart, widgets/cp_widgets.dart, widgets/cp_nav_bar.dart, this file.

## Not verified
No Flutter SDK was available when this was produced, so `flutter pub get`, `flutter analyze`,
`flutter test` and on-device checks were NOT run. Only a bracket-balance check was done.

## Pre-existing behaviour left as is
- Reports > "Reset / clear all records" clears the in-memory lists only; it does not clear the Hive boxes, so data returns after restart.
- The Works edit sheet changes total/received but not wage, km or other-charge fields.
