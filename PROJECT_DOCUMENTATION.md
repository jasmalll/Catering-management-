# CaterPro – Project Documentation

This file consolidates the Markdown documentation that was previously distributed across multiple project files. Original project notes are preserved below, grouped by source filename.



---

## Source: `COMPACT-UI-UPDATE.md`

# CaterPro Compact UI Update

This update applies a UI-only compact design pass.

## Changes
- Enabled compact visual density and smaller material tap-target sizing.
- Reduced global AppBar title size, card corner radius, input-field padding, and button height.
- Reduced bottom navigation container margins, padding, icon size, and label size.
- Tightened larger padding values across the Home, Works, Expenses, Summary, and Calendar screens.

## Preserved
- Hive storage and existing data boxes.
- Models, providers, calculations, CRUD operations, notifications, backup/restore, and PDF generation.
- Existing navigation destinations and screen functionality.

No database migration or data reset is included.


---

## Source: `README-PREMIUM.md`

# CaterPro Premium UI Edition

A refreshed Flutter UI edition based on the supplied CaterPro project. The existing product scope is intentionally preserved:

- Home dashboard and financial snapshot
- Works: create, view, edit and delete event/work records
- Event, venue, reporting time and pax details
- Income, received and pending amount calculations
- Expenses and expense categories
- Monthly reports and financial summary
- Calendar
- Light and dark themes (saved locally)
- PDF export/sharing
- Hive local storage, backup/restore and notifications

## UI refresh

- Premium forest-green + soft-mint visual system
- Updated light/dark themes, surfaces, cards, inputs and buttons
- Refined rounded bottom navigation with animated selection and icon scaling
- Dashboard fade/slide entrance animation
- Material 3 components and responsive Flutter layouts

## Run

```bash
flutter pub get
flutter run
```

## Build web

```bash
flutter build web --release --base-href "/CaterPro-Web/"
```

For a different GitHub Pages repository, change the base-href to `/<repository-name>/`.

This is a UI-focused refresh. It does not add staff, inventory, payroll, multi-business, or cloud-sync modules; those were intentionally excluded from the requested scope.


---

## Source: `README.md`

# Catering-management-


---

## Source: `UI-REDESIGN-NOTES.md`

# CaterPro UI Refresh

## Design direction
- Premium, clean catering-business dashboard using off-white surfaces, deep navy hero area, restrained green/amber accents, rounded surfaces, clearer spacing and stronger typography.
- Redesigned dashboard with dynamic Cash in Hand, Received, Pending, income, expenses, collection progress and recent works.
- Updated global light/dark theme, input styling, card styling, navigation bar and primary buttons.
- Updated Works, Expenses, Summary and Calendar surface backgrounds to respect the selected theme where those screens used hard-coded white surfaces.
- Fixed Flutter 3.47+ web build compatibility by using `CardThemeData` instead of `CardTheme`.

## Functionality preserved
- Hive local storage for works, expenses and theme setting.
- Work and expense add/edit/delete workflows.
- Paid/Pending toggle and existing calculations.
- PDF/export/backup/restore services and notifications.
- Summary month selection, calendar events and bottom navigation.

## After copying these files into the project
Run:

```bash
flutter pub get
flutter analyze
flutter build web
```

This package is source code; always test the app and verify the GitHub Actions build before relying on the live site.


---

## Source: `UPGRADE_NOTES.md`

# CaterPro Complete Upgrade Notes

## Included in this update
- Added app-wide light/dark theme controller (`lib/theme/caterpro_theme_controller.dart`).
- Theme preference is persisted locally using Hive `settings_box`.
- Added a Light/Dark mode toggle to the Home dashboard overflow menu.
- Added premium Material 3 theme foundations: off-white light surfaces, deep charcoal dark surfaces, emerald accent, rounded cards, modern inputs, and themed navigation bar.
- Changed page scaffold backgrounds to use the active theme.
- Preserved the existing page structure and data/business logic files for works, expenses, summary, calendar, backup/restore, PDF and notifications.

## How to switch themes
Open CaterPro -> Home -> top-right three-dot menu -> **Switch to Dark Mode** or **Switch to Light Mode**. Your preference is saved on the device.

## Important validation note
This environment did not have the Flutter SDK available, so `flutter analyze`, web build, and Android build could not be executed here. Some older UI widgets in the original project use fixed colors; those individual elements may need additional theme-aware styling after a device/browser visual QA pass. Run `flutter pub get`, `flutter analyze`, and `flutter build web` in a Flutter-enabled environment before deployment.

## Existing app functionality
The original provider, model, storage, backup, PDF, notification, and page source files are retained. No intentional changes were made to the work/expense calculation rules or the backup JSON format.


---

## Source: `ios/Runner/Assets.xcassets/LaunchImage.imageset/README.md`

# Launch Screen Assets

You can customize the launch screen with your own desired assets by replacing the image files in this directory.

You can also do it by opening your Flutter project's Xcode project with `open ios/Runner.xcworkspace`, selecting `Runner/Assets.xcassets` in the Project Navigator and dropping in the desired images.
